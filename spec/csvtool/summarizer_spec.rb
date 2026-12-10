# frozen_string_literal: true

RSpec.describe Csvtool::Summarizer do
  def summarize(text, month: nil)
    described_class.new(table(text), group_by: '分類', sum: '金額', month:).run
  end

  it '分類ごとに件数と合計を出す。表記のばらつきは同じ分類と見なす' do
    result = summarize("分類,金額\nｶﾒﾗ,\"1,200\"\n本,¥300\nカメラ ,800\n")
    expect(result.headers).to eq %w[分類 件数 金額の合計]
    expect(result.rows).to eq [['カメラ', 2, '2000'], ['本', 1, '300']]
  end

  it '月ごとにも分け、月の順に並べる' do
    result = summarize("分類,金額,日\n本,1,2026/10/1\n本,2,2026年9月30日\n本,3,2026-09-01\n", month: '日')
    expect(result.headers.first).to eq '月'
    expect(result.rows).to eq [['2026-09', '本', 2, '5'], ['2026-10', '本', 1, '1']]
  end

  it '小数の誤差が出ない' do
    result = summarize("分類,金額\nA,0.1\nA,0.2\nB,£1.5\nB,£1.75\n")
    expect(result.rows).to eq [['A', 2, '0.30'], ['B', 2, '3.25']]
  end

  it '桁の大きい金額も、1円まで正しく足す' do
    expect(summarize("分類,金額\nA,9007199254740993\nA,1\n").total_amount).to eq '9007199254740994'
  end

  it '読めない行は集計から除き、行番号と理由を記録する' do
    result = summarize("分類,金額,日\n本,未定,2026/9/1\n本,,2026/9/1\n本,5,2026/9/31\n本,7,2026/9/1\n", month: '日')
    expect(result.rows).to eq [['2026-09', '本', 1, '7']]
    expect(result.skipped.map(&:number)).to eq [2, 3, 4]
    expect(result.skipped.last.reason).to eq '日「2026/9/31」を日付として読めません'
  end

  it '「1,200」が2つの列に分かれてしまった行は、1 と数えずに除く' do
    result = summarize("分類,金額\n本,1,200\n")
    expect(result.rows).to be_empty
    expect(result.skipped.first.reason).to include '列の数が見出しと違います'
  end

  it '分類が空欄の行は「(空欄)」として集計する' do
    expect(summarize("分類,金額\n,5\n").rows).to eq [['(空欄)', 1, '5']]
  end

  it '違う通貨が混ざっているときは、合計せずにエラーにする' do
    expect { summarize("分類,金額\nA,¥100\nA,£1\n") }.to raise_error(Csvtool::Error, /違う通貨/)
  end
end
