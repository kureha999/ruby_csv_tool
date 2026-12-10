# frozen_string_literal: true

module Csvtool
  # 表記のばらつきをそろえ、重複した行を除く。
  # 直せない値は元のまま残し、直せない値と除いた行を issues に記録する
  class Cleaner
    Issue = Data.define(:row, :kind, :column, :reason)

    REVIEW = '要確認'
    DUPLICATE = '重複'
    REASONS = {
      date: '日付として読めないか、存在しない日付です',
      phone: '電話番号として読めません(0 で始まる10桁か11桁ではない)'
    }.freeze

    attr_reader :rows, :issues

    def initialize(table, dates: [], phones: [], uniques: [])
      @table = table
      @types = {} # 列の番号 => :date か :phone
      dates.each { |name| @types[table.column_index(name)] = :date }
      phones.each { |name| @types[table.column_index(name)] = :phone }
      @unique_indexes = uniques.map { |name| table.column_index(name) }
      @rows = []
      @issues = []
      @first_numbers = {} # 重複を比べる値 => 最初に出てきた行番号
    end

    def run
      @table.rows.each { |row| @table.misaligned?(row) ? keep_as_is(row) : clean(row) }
      self
    end

    def count(kind)
      issues.count { |issue| issue.kind == kind }
    end

    private

    # 列の数が違う行は、値が隣の列にずれている恐れがあるので、何も変えずに残す
    def keep_as_is(row)
      @rows << row.fields
      add_issue(row, REVIEW, nil, @table.misaligned_reason(row))
    end

    def clean(row)
      converted = row.fields.each_with_index.map { |value, index| convert(value, index) }
      values = converted.zip(row.fields).map { |value, original| value || original }

      first_number = find_duplicate(values, row.number)
      if first_number
        names = @table.headers.values_at(*@unique_indexes).join('、')
        add_issue(row, DUPLICATE, names, "#{first_number} 行目と同じ値のため除きました")
      else
        @rows << values
        add_review_issues(row, converted)
      end
    end

    def add_review_issues(row, converted)
      converted.each_with_index do |value, index|
        add_issue(row, REVIEW, @table.headers[index], REASONS[@types[index]]) if value.nil?
      end
    end

    # 整えた値を返す。直せないときは nil を返す
    def convert(value, index)
      text = Normalizer.text(value)
      return text if text.empty?

      case @types[index]
      when :date then Normalizer.date(text)
      when :phone then Normalizer.phone(text)
      else text
      end
    end

    # 同じ値の行がすでにあれば、その行番号を返す。空欄があるときは重複と見なさない
    def find_duplicate(values, number)
      key = values.values_at(*@unique_indexes)
      return nil if key.empty? || key.any?(&:empty?)

      first_number = @first_numbers[key]
      @first_numbers[key] ||= number
      first_number
    end

    def add_issue(row, kind, column, reason)
      @issues << Issue.new(row:, kind:, column:, reason:)
    end
  end
end
