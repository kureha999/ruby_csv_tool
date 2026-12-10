# frozen_string_literal: true

RSpec.describe Csvtool::TextTable do
  it '全角の文字を2文字分と数えて、列をそろえる' do
    expect(described_class.render(%w[分類 件数], [['本', 5], ['文房具', 12]], right: [1])).to eq <<~TABLE.chomp
      分類    件数
      ------  ----
      本         5
      文房具    12
    TABLE
  end
end
