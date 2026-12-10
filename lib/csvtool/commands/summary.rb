# frozen_string_literal: true

module Csvtool
  module Commands
    # summary: CSV を集計する
    class Summary < Base
      NAME = 'summary'
      DESCRIPTION = 'CSV を集計し、件数と合計を出す'

      private

      def define_options(parser)
        parser.banner = "#{DESCRIPTION}\n\n使い方: bin/csvtool summary 入力.csv -o 出力.csv --group-by 列名 --sum 列名 [オプション]"
        parser.separator ''
        parser.separator '列の指定:'
        parser.on('--group-by COLUMN', 'この列の値ごとに集計する(必須)') { |name| @options[:group_by] = name }
        parser.on('--sum COLUMN', '合計する金額や数量の列(必須)') { |name| @options[:sum] = name }
        parser.on('--month COLUMN', '日付の列。指定すると月ごとにも分ける') { |name| @options[:month] = name }
        define_encoding_option(parser)
      end

      def execute(arguments)
        input = input_path(arguments)
        require_option!(:output, '出力先(-o)')
        require_option!(:group_by, '集計する列(--group-by)')
        require_option!(:sum, '合計する列(--sum)')
        files = OutputFiles.new([@options[:output]], input:, **@options.slice(:force, :bom))
        files.check!

        table = CsvReader.read(input, encoding: @options[:encoding])
        summary = Summarizer.new(table, **@options.slice(:group_by, :sum, :month)).run
        files.write([summary.headers, *summary.rows])
        report(table, summary)
      end

      def report(table, summary)
        last = summary.headers.size - 1
        @out.puts TextTable.render(summary.headers, summary.rows, right: [last - 1, last])
        @out.puts
        @out.puts "入力: #{table.rows.size} 行 / 集計: #{summary.total_count} 行 / 合計: #{summary.total_amount}"
        report_skipped(summary.skipped)
        @out.puts "集計結果 → #{@options[:output]}"
      end

      def report_skipped(skipped)
        @out.puts "集計から除いた行: #{skipped.size} 行"
        skipped.each { |row| @out.puts "  #{row.number} 行目: #{row.reason}" }
      end
    end
  end
end
