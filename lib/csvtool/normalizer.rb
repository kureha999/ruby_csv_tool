# frozen_string_literal: true

require 'date'

module Csvtool
  # 1つの値を整える関数の集まり。
  # date / phone / amount は、読めない値のときに nil を返す(推測で直さない)
  module Normalizer
    DATE_PATTERNS = [
      %r{\A(\d{4})/(\d{1,2})/(\d{1,2})\z},
      /\A(\d{4})-(\d{1,2})-(\d{1,2})\z/,
      /\A(\d{4})年(\d{1,2})月(\d{1,2})日\z/
    ].freeze

    # 電話番号の区切りに使われる文字(ハイフンに似た文字、かっこ、空白)
    PHONE_SEPARATORS = /[-‐‑–—―−－ー()（）[:space:]]/

    # 例: 1200 / 1,200 / ¥1,200 / -¥1,200 / £51.77 / 1,200円
    AMOUNT_PATTERN = /\A(?<minus>-)?(?<symbol>[¥£$€])?(?<number>(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?)(?<yen>円)?\z/

    module_function

    # 前後の空白を除き、全角の英数字を半角に、半角カナを全角にする。
    # NFKC を全体にかけると「㈱」が「(株)」に変わるので、半角カナの部分だけにかける
    def text(value)
      value.to_s
           .gsub(/\A[[:space:]]+|[[:space:]]+\z/, '')
           .tr('０-９Ａ-Ｚａ-ｚ', '0-9A-Za-z')
           .gsub(/[｡-ﾟ]+/) { |kana| full_width_kana(kana) }
    end

    def full_width_kana(kana)
      # 相手のいない濁点・半濁点は、前の文字に重ならない「゛」「゜」にする
      kana.unicode_normalize(:nfkc).tr("\u3099\u309A", '゛゜')
    end

    # "2026-01-05" の形の文字列を返す。存在しない日付は nil
    def date(value)
      string = text(value).tr('／－', '/-')
      match = DATE_PATTERNS.filter_map { |pattern| pattern.match(string) }.first
      return nil if match.nil?

      year, month, day = match.captures.map(&:to_i)
      return nil unless Date.valid_date?(year, month, day)

      Date.new(year, month, day).iso8601
    end

    # 数字だけの文字列を返す。0 で始まる10桁か11桁でなければ nil
    def phone(value)
      digits = text(value).gsub(PHONE_SEPARATORS, '')
      digits if digits.match?(/\A0\d{9,10}\z/)
    end

    # [金額, 通貨記号] を返す。金額は、小数の誤差が出ない Rational にする
    def amount(value)
      # Shift_JIS の「¥」は、UTF-8 に変換すると「\」になる
      string = text(value).tr('￥\\\\￡＄，．－−', '¥¥£$,.\--')
      match = AMOUNT_PATTERN.match(string)
      return nil if match.nil?

      number = Rational(match[:number].delete(','))
      number = -number if match[:minus]
      [number, match[:symbol] || (match[:yen] && '¥')]
    end
  end
end
