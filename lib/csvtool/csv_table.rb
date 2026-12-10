# frozen_string_literal: true

module Csvtool
  # 1行分のデータ。number は、表計算ソフトで開いたときの行番号(見出しが1行目)
  Row = Data.define(:number, :fields)

  # 読み込んだ CSV。headers は見出しの配列、rows は Row の配列
  CsvTable = Data.define(:headers, :rows, :blank_count) do
    # 列名から、左から何番目の列か(0 始まり)を返す
    def column_index(name)
      wanted = Normalizer.text(name)
      indexes = headers.each_index.select { |index| Normalizer.text(headers[index]) == wanted }

      raise Error, missing_message(name) if indexes.empty?
      raise Error, "「#{name}」という列が#{indexes.size}つあります。どちらか分かるように、CSV の見出しを変えてください。" if indexes.size > 1

      indexes.first
    end

    # 見出しと列の数が違う行は、値が隣の列にずれている恐れがある
    def misaligned?(row)
      row.fields.size != headers.size
    end

    def misaligned_reason(row)
      "列の数が見出しと違います(見出し #{headers.size} 列、この行 #{row.fields.size} 列)"
    end

    private

    def missing_message(name)
      "「#{name}」という列が見つかりません。\n" \
        "この CSV の列: #{headers.join('、')}\n" \
        'オプションの列名を、上のどれかに直してください。'
    end
  end
end
