# frozen_string_literal: true

require 'csv'

module Csvtool
  # CSV ファイルを、文字コードを判定して読み込む
  class CsvReader
    BOM = "\uFEFF"
    ENCODINGS = { 'utf-8' => Encoding::UTF_8, 'shift_jis' => Encoding::CP932, 'cp932' => Encoding::CP932 }.freeze

    def self.read(path, encoding: nil)
      new(path, encoding).read
    end

    def initialize(path, encoding)
      @path = path
      @encoding = encoding
    end

    def read
      raise Error, "ファイルが見つかりません: #{@path}\nファイル名とフォルダを確認してください。" unless File.file?(@path)

      records = parse(decode(File.binread(@path)))
      raise Error, "見出しの行がありません: #{@path}\n1行目に列名がある CSV を指定してください。" if records.first.nil? || records.first.empty?

      build_table(records)
    end

    private

    # UTF-8 として正しければ UTF-8、そうでなければ Shift_JIS(CP932)と判定する。
    # 日本語の Shift_JIS が、偶然 UTF-8 としても正しくなることはほとんどないため
    def decode(bytes)
      candidates = @encoding ? [ENCODINGS.fetch(@encoding)] : [Encoding::UTF_8, Encoding::CP932]
      candidates.each do |encoding|
        text = bytes.dup.force_encoding(encoding)
        return text.encode(Encoding::UTF_8).delete_prefix(BOM) if text.valid_encoding?
      rescue Encoding::UndefinedConversionError
        next
      end
      raise Error, encoding_message
    end

    def encoding_message
      if @encoding
        "#{@encoding} として読めない文字があります: #{@path}\n--encoding を外すと、文字コードを自動で判定します。"
      else
        "文字コードを判定できません: #{@path}\nUTF-8 か Shift_JIS の CSV として保存し直してください。"
      end
    end

    def parse(text)
      CSV.parse(text)
    rescue CSV::MalformedCSVError => e
      raise Error, "CSV の形式が正しくありません: #{@path}(#{e.line_number} 行目の付近)\n" \
                   '「"」の閉じ忘れや、改行コードの混在がないか確認してください。'
    end

    # 何も書かれていない行は読み飛ばす。行番号がずれないように、番号を付けてから除く
    def build_table(records)
      rows = records.each.with_index(1).map { |fields, number| Row.new(number:, fields:) }.drop(1)
      blank_rows, data_rows = rows.partition { |row| row.fields.empty? }
      CsvTable.new(headers: records.first.map(&:to_s), rows: data_rows, blank_count: blank_rows.size)
    end
  end
end
