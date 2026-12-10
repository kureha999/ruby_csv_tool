# frozen_string_literal: true

module Csvtool
  # コマンドの入口。サブコマンドを選んで実行し、終了コードを返す(成功 0、エラー 1)
  class CLI
    COMMANDS = {
      'clean' => Commands::Clean,
      'summary' => Commands::Summary,
      'collect' => Commands::Collect
    }.freeze

    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
    end

    def run(argv)
      # 環境によっては引数が UTF-8 と見なされず、日本語の列名と比べられないため
      name, *arguments = argv.map { |argument| argument.dup.force_encoding(Encoding::UTF_8) }
      run_command(name, arguments)
      0
    rescue Error => e
      fail_with(e.message)
    rescue OptionParser::ParseError => e
      fail_with(option_message(e))
    rescue SystemCallError => e
      fail_with("ファイルを読み書きできませんでした(#{e.message})。\nフォルダの権限と空き容量を確認してください。")
    rescue Interrupt
      fail_with('中断しました。出力ファイルは作っていません。')
    rescue StandardError => e
      fail_with("想定外のエラーが起きました(#{e.class}: #{e.message})。\n入力ファイルとオプションを確認してください。")
    end

    private

    def run_command(name, arguments)
      case name
      when nil, '-h', '--help', 'help' then @out.puts(help)
      when '--version' then @out.puts("csvtool #{VERSION}")
      else
        command = COMMANDS[name]
        raise Error, "「#{name}」というコマンドはありません。\n使えるコマンド: #{COMMANDS.keys.join('、')}" if command.nil?

        command.new(out: @out).run(arguments)
      end
    end

    def fail_with(message)
      @err.puts "エラー: #{message}"
      1
    end

    def option_message(error)
      option = error.args.join(' ')
      reason = case error
               when OptionParser::MissingArgument then "#{option} の後に値を指定してください。"
               when OptionParser::InvalidArgument then "オプションの値が正しくありません: #{option}"
               else "使えないオプションです: #{option}"
               end
      "#{reason}\n使い方は --help で確認できます。"
    end

    def help
      commands = COMMANDS.map { |name, command| "  #{name.ljust(9)}#{command::DESCRIPTION}" }.join("\n")
      <<~HELP
        CSV の整形・集計と、Web ページからのデータ収集を行うツール

        使い方: bin/csvtool コマンド [オプション]

        コマンド:
        #{commands}

        それぞれの詳しい使い方: bin/csvtool コマンド --help
      HELP
    end
  end
end
