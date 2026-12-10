# frozen_string_literal: true

module Csvtool
  # 画面に表示する表。全角の文字を2文字分の幅として数え、列をそろえる
  module TextTable
    module_function

    # right は、右にそろえる列の番号(0 始まり)
    def render(headers, rows, right: [])
      table = [headers, *rows].map { |row| row.map(&:to_s) }
      widths = table.transpose.map { |column| column.map { |value| width(value) }.max }
      lines = table.map { |row| line(row, widths, right) }
      lines.insert(1, widths.map { |size| '-' * size }.join('  ')).join("\n")
    end

    def line(row, widths, right)
      cells = row.zip(widths).each_with_index.map { |(value, size), index| pad(value, size, right.include?(index)) }
      cells.join('  ').rstrip
    end

    def pad(value, size, right)
      space = ' ' * (size - width(value))
      right ? space + value : value + space
    end

    def width(value)
      value.each_char.sum { |char| char.match?(/[\u0000-\u10FF｡-ﾟ]/) ? 1 : 2 }
    end
  end
end
