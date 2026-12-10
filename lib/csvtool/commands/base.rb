# frozen_string_literal: true

require 'optparse'

module Csvtool
  module Commands
    # 3つのサブコマンドに共通する処理(オプションの解析、--help、出力先の指定)
    class Base
      def initialize(out: $stdout)
        @out = out
        @options = { force: false, bom: true }
      end

      def run(argv)
        parser = build_parser
        arguments = parser.parse(argv)
        return @out.puts(parser.help) if @options[:help]

        execute(arguments)
      end

      private

      def build_parser
        OptionParser.new do |parser|
          parser.require_exact = true # --for のような省略を受け付けない
          parser.version = VERSION
          define_options(parser)
          parser.separator ''
          parser.separator '共通のオプション:'
          define_common_options(parser)
        end
      end

      def define_common_options(parser)
        parser.on('-o', '--output FILE', '結果を書き出す CSV(必須)') { |value| @options[:output] = value }
        parser.on('--force', '出力先に同じ名前のファイルがあれば上書きする') { @options[:force] = true }
        parser.on('--no-bom', 'BOM なしの UTF-8 で書き出す(初期値は Excel で開ける BOM 付き)') { @options[:bom] = false }
        parser.on('-h', '--help', 'この説明を表示する') { @options[:help] = true }
      end

      def define_encoding_option(parser)
        parser.on('--encoding NAME', CsvReader::ENCODINGS.keys,
                  '入力の文字コード(utf-8 / shift_jis / cp932)。省略すると自動で判定する') do |value|
          @options[:encoding] = value
        end
      end

      def input_path(arguments)
        raise Error, "入力の CSV を1つ指定してください。\n#{help_hint}" unless arguments.size == 1

        arguments.first
      end

      def require_option!(key, name)
        raise Error, "#{name} を指定してください。\n#{help_hint}" if @options[key].to_s.empty?
      end

      def help_hint
        "使い方は bin/csvtool #{self.class::NAME} --help で確認できます。"
      end
    end
  end
end
