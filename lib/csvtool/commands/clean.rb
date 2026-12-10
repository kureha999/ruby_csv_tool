# frozen_string_literal: true

module Csvtool
  module Commands
    # clean: 表記がばらついた CSV を整える
    class Clean < Base
      NAME = 'clean'
      DESCRIPTION = '表記がばらついた CSV を整え、重複を除く'
      REVIEW_HEADERS = %w[行番号 区分 対象の列 理由].freeze

      private

      def define_options(parser)
        @options.update(dates: [], phones: [], uniques: [])
        parser.banner = "#{DESCRIPTION}\n\n使い方: bin/csvtool clean 入力.csv -o 出力.csv [オプション]"
        parser.separator ''
        parser.separator '列の指定(2つ以上の列は、オプションを繰り返して指定する):'
        parser.on('--date COLUMN', '日付の列。2026-01-05 の形にそろえる') { |name| @options[:dates] << name }
        parser.on('--phone COLUMN', '電話番号の列。数字だけにそろえる') { |name| @options[:phones] << name }
        parser.on('--unique COLUMN', '同じ値の行を重複と見なす列。最初の1行を残す',
                  '(繰り返したときは、全部の列が同じ行だけを重複と見なす)') { |name| @options[:uniques] << name }
        define_encoding_option(parser)
      end

      def execute(arguments)
        input = input_path(arguments)
        require_option!(:output, '出力先(-o)')
        files = OutputFiles.new([@options[:output], review_path], input:, **@options.slice(:force, :bom))
        files.check!

        table = CsvReader.read(input, encoding: @options[:encoding])
        cleaner = Cleaner.new(table, **@options.slice(:dates, :phones, :uniques)).run
        files.write([table.headers, *cleaner.rows], review_rows(table, cleaner.issues))
        report(table, cleaner)
      end

      # output/a.csv に書き出すとき、要確認の一覧は output/a_review.csv にする
      def review_path
        extension = File.extname(@options[:output])
        "#{@options[:output].delete_suffix(extension)}_review#{extension}"
      end

      # 除いた行も元に戻せるように、元の行の値をすべて付ける
      def review_rows(table, issues)
        rows = issues.map { |issue| [issue.row.number, issue.kind, issue.column, issue.reason, *issue.row.fields] }
        [[*REVIEW_HEADERS, *table.headers.map { |header| "元の#{header}" }], *rows]
      end

      def report(table, cleaner)
        @out.puts "入力:   #{table.rows.size} 行"
        @out.puts "出力:   #{cleaner.rows.size} 行 → #{@options[:output]}"
        @out.puts "重複:   #{cleaner.count(Cleaner::DUPLICATE)} 行(除いた行)"
        @out.puts "要確認: #{cleaner.count(Cleaner::REVIEW)} 件(直せず、元の値のまま残した)"
        @out.puts "空行:   #{table.blank_count} 行(何も書かれていないので読み飛ばした)" if table.blank_count.positive?
        @out.puts "重複と要確認の一覧 → #{review_path}"
      end
    end
  end
end
