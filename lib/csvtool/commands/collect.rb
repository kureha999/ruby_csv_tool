# frozen_string_literal: true

module Csvtool
  module Commands
    # collect: Web ページから一覧を集めて CSV にする
    class Collect < Base
      NAME = 'collect'
      DESCRIPTION = '練習用サイトから本の一覧を集めて CSV にする'
      DEFAULT_PAGES = 3

      def initialize(out: $stdout, collector: BookCollector.new)
        super(out:)
        @collector = collector
      end

      private

      def define_options(parser)
        @options[:pages] = DEFAULT_PAGES
        parser.banner = "#{DESCRIPTION}\n対象は #{BookCollector::SITE} だけ\n\n" \
                        '使い方: bin/csvtool collect -o 出力.csv [オプション]'
        parser.separator ''
        parser.separator '集める量:'
        parser.on('--pages N', OptionParser::DecimalInteger, "集めるページ数(初期値は #{DEFAULT_PAGES})") do |number|
          @options[:pages] = number
        end
      end

      def execute(arguments)
        raise Error, "collect に入力ファイルは要りません: #{arguments.join(' ')}\n#{help_hint}" unless arguments.empty?

        require_option!(:output, '出力先(-o)')
        raise Error, '--pages には 1 以上の数を指定してください。' unless @options[:pages].positive?

        files = OutputFiles.new([@options[:output]], **@options.slice(:force, :bom))
        files.check!

        @out.puts "#{BookCollector::SITE} から集めます(1回ごとに1秒以上あけます)"
        books = @collector.collect(@options[:pages]) { |page, count| @out.puts "  #{page} ページ目: #{count} 件" }
        files.write([BookCollector::HEADERS, *books])
        @out.puts "合計 #{books.size} 件 → #{@options[:output]}"
      end
    end
  end
end
