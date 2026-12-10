# frozen_string_literal: true

require 'csv'
require 'fileutils'
require 'tempfile'

module Csvtool
  # 結果の CSV を書き出す。
  # 一時ファイルにすべて書き終えてから名前を変えるので、途中で失敗しても書きかけのファイルが残らない
  class OutputFiles
    def initialize(paths, input: nil, force: false, bom: true)
      @paths = paths
      @input = input
      @force = force
      @bom = bom
    end

    # 時間のかかる処理を始める前にも呼び、書けないと分かっているときは早く止める
    def check!
      @paths.each do |path|
        raise Error, "出力先がフォルダになっています: #{path}\nファイル名まで指定してください。" if File.directory?(path)
        raise Error, "出力先が入力ファイルと同じです: #{path}\n元のデータを守るため、別の名前を指定してください。" if same_as_input?(path)
        next if @force || !File.exist?(path)

        raise Error, "出力先に同じ名前のファイルがあります: #{path}\n別の名前にするか、上書きしてよければ --force を付けてください。"
      end
    end

    # tables は、@paths と同じ順に並べた「行の配列」
    def write(*tables)
      temp_paths = []
      @paths.zip(tables) { |path, rows| temp_paths << write_temp(path, rows) }
      check!
      temp_paths.zip(@paths) { |temp_path, path| File.rename(temp_path, path) }
    ensure
      FileUtils.rm_f(temp_paths)
    end

    private

    def same_as_input?(path)
      @input && File.identical?(path, @input)
    end

    def write_temp(path, rows)
      folder = File.dirname(path)
      FileUtils.mkdir_p(folder)
      file = Tempfile.create('.csvtool', folder, encoding: 'UTF-8')
      file.write(CsvReader::BOM) if @bom
      rows.each { |row| file.write(to_line(row)) }
      file.chmod(0o666 & ~File.umask) # 一時ファイルは本人しか読めないので、通常の権限に戻す
      file.close
      file.path
    rescue StandardError, Interrupt
      FileUtils.rm_f(file.path) if file
      raise
    end

    # 空文字は「""」ではなく、何も書かない空欄にする
    def to_line(row)
      CSV.generate_line(row.map { |value| value.to_s.empty? ? nil : value })
    end
  end
end
