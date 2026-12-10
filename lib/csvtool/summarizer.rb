# frozen_string_literal: true

module Csvtool
  # 指定した列の値ごとに(必要なら月ごとにも)、件数と合計を出す
  class Summarizer
    Group = Struct.new(:row_count, :total)
    Skipped = Data.define(:number, :reason)

    BLANK_LABEL = '(空欄)'

    attr_reader :skipped

    def initialize(table, group_by:, sum:, month: nil)
      @table = table
      @names = { group: group_by, sum:, month: }
      @group_index = table.column_index(group_by)
      @sum_index = table.column_index(sum)
      @month_index = month && table.column_index(month)
      @groups = {} # [月, 分類] => Group。月で分けないときは [分類]
      @skipped = []
      @currencies = {} # 通貨記号 => 最初に出てきた行番号
    end

    def run
      @table.rows.each { |row| add(row) }
      raise Error, currency_message if @currencies.size > 1

      self
    end

    def headers
      [*('月' if @month_index), @names[:group], '件数', "#{@names[:sum]}の合計"]
    end

    # 月の順に並べる。同じ月の中は、分類が CSV に初めて出てきた順
    def rows
      names = @groups.keys.map(&:last).uniq
      sorted = @groups.sort_by { |(*month, name), _| [month, names.index(name)] }
      sorted.map { |key, group| [*key, group.row_count, format_amount(group.total)] }
    end

    def total_count
      @groups.values.sum(&:row_count)
    end

    def total_amount
      format_amount(@groups.values.sum(&:total))
    end

    private

    def add(row)
      reason = skip_reason(row)
      return @skipped << Skipped.new(number: row.number, reason:) if reason

      amount, currency = Normalizer.amount(row.fields[@sum_index])
      @currencies[currency] ||= row.number if currency
      group = (@groups[group_key(row)] ||= Group.new(0, 0r))
      group.row_count += 1
      group.total += amount
    end

    # 集計できない理由を返す。集計できる行なら nil
    def skip_reason(row)
      return @table.misaligned_reason(row) if @table.misaligned?(row)

      amount = row.fields[@sum_index]
      return "#{@names[:sum]}「#{amount}」を数値として読めません" if Normalizer.amount(amount).nil?
      return nil if @month_index.nil?

      date = row.fields[@month_index]
      "#{@names[:month]}「#{date}」を日付として読めません" if Normalizer.date(date).nil?
    end

    def group_key(row)
      name = Normalizer.text(row.fields[@group_index])
      name = BLANK_LABEL if name.empty?
      return [name] if @month_index.nil?

      [Normalizer.date(row.fields[@month_index])[0, 7], name] # "2026-01-05" の先頭7文字が月
    end

    # 円とポンドなどを足した合計には意味がないので、止めて知らせる
    def currency_message
      found = @currencies.map { |currency, number| "#{currency}(#{number} 行目など)" }.join('、')
      "「#{@names[:sum]}」に違う通貨が混ざっているため、合計できません: #{found}\n通貨ごとに CSV を分けてください。"
    end

    # 小数の桁数を、全部の合計でそろえる(例: 103.50 と 51.77)
    def format_amount(amount)
      format("%.#{decimal_places}f", amount)
    end

    def decimal_places
      @decimal_places ||= (0..).find do |places|
        @groups.values.all? { |group| (group.total * (10**places)).denominator == 1 }
      end
    end
  end
end
