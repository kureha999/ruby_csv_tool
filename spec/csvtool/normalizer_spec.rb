# frozen_string_literal: true

RSpec.describe Csvtool::Normalizer do
  describe '.text' do
    {
      '　 架空 太郎 　' => '架空 太郎',
      'ＡＢＣａｂｃ１２３' => 'ABCabc123',
      'ｶﾞｯｺｳ ﾊﾟﾝ' => 'ガッコウ パン',
      '㈱サンプル①' => '㈱サンプル①',
      '髙橋﨑神' => '髙橋﨑神',
      'あﾞ' => 'あ゛',
      nil => ''
    }.each do |input, expected|
      it "#{input.inspect} を #{expected.inspect} にする" do
        expect(described_class.text(input)).to eq expected
      end
    end
  end

  describe '.date' do
    ['2026/1/5', '2026年1月5日', '2026-01-05', '２０２６／１／５', ' 2026/01/05 '].each do |input|
      it "#{input.inspect} を 2026-01-05 にする" do
        expect(described_class.date(input)).to eq '2026-01-05'
      end
    end

    it 'うるう年の2月29日を読める' do
      expect(described_class.date('2028/2/29')).to eq '2028-02-29'
    end

    ['2026/2/30', '2026/2/29', '2026年13月1日', '2026/1/5 10:30', '1/5', '未定', '', nil].each do |input|
      it "#{input.inspect} は nil を返す" do
        expect(described_class.date(input)).to be_nil
      end
    end
  end

  describe '.phone' do
    ['090-0000-0001', '０９０－００００－０００１', '(090)0000 0001', '090ー0000ー0001', '09000000001'].each do |input|
      it "#{input.inspect} を、先頭の 0 を残して数字だけにする" do
        expect(described_class.phone(input)).to eq '09000000001'
      end
    end

    it '10桁の固定電話を読める' do
      expect(described_class.phone('03-0000-0016')).to eq '0300000016'
    end

    ['90-0000-0001', '+81-90-0000-0001', '090-0000-0001 内線2', '090-0000', ''].each do |input|
      it "#{input.inspect} は、推測で直さず nil を返す" do
        expect(described_class.phone(input)).to be_nil
      end
    end
  end

  describe '.amount' do
    {
      '1200' => [1200, nil],
      '1,200' => [1200, nil],
      '¥1,200' => [1200, '¥'],
      '￥１，２００' => [1200, '¥'],
      '1,200円' => [1200, '¥'],
      '£51.77' => [Rational('51.77'), '£'],
      '-¥1,200' => [-1200, '¥'],
      '－1200' => [-1200, nil]
    }.each do |input, expected|
      it "#{input.inspect} を読める" do
        expect(described_class.amount(input)).to eq expected
      end
    end

    it 'Shift_JIS の「¥」が変わった「\」を、円として読む' do
      expect(described_class.amount('\1,200')).to eq [1200, '¥']
    end

    ['未定', '1,20', '1.2.3', '約1200', '', nil].each do |input|
      it "#{input.inspect} は nil を返す" do
        expect(described_class.amount(input)).to be_nil
      end
    end
  end
end
