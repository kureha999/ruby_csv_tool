# frozen_string_literal: true

RSpec.describe Csvtool::CsvReader do
  let(:text) { "氏名,会社\n髙橋　見本,㈱サンプル\n" }

  {
    'UTF-8(BOM なし)' => ->(text) { text },
    'UTF-8(BOM 付き)' => ->(text) { "﻿#{text}" },
    'Shift_JIS(CP932)' => ->(text) { text.encode('CP932') }
  }.each do |name, convert|
    it "#{name} を自動で判定して読む" do
      table = described_class.read(write_file('in.csv', convert.call(text)))
      expect(table.headers).to eq %w[氏名 会社]
      expect(table.rows.first.fields).to eq %w[髙橋　見本 ㈱サンプル]
    end
  end

  it '文字コードを指定して読む' do
    table = described_class.read(write_file('in.csv', text.encode('CP932')), encoding: 'shift_jis')
    expect(table.headers).to eq %w[氏名 会社]
  end

  it '指定した文字コードで読めないときは、エラーにする' do
    file = write_file('in.csv', text.encode('CP932'))
    expect { described_class.read(file, encoding: 'utf-8') }.to raise_error(Csvtool::Error, /utf-8 として読めない/)
  end

  it 'UTF-8 でも Shift_JIS でもないときは、エラーにする' do
    file = write_file('in.csv', "\xFF\xFE\x00".b)
    expect { described_class.read(file) }.to raise_error(Csvtool::Error, /文字コードを判定できません/)
  end

  it '空行を読み飛ばしても、行番号は表計算ソフトの行と同じになる' do
    table = described_class.read(write_file('in.csv', "A,B\n1,\"改行\nあり\"\n\n3,4\n"))
    expect(table.rows.map(&:number)).to eq [2, 4]
    expect(table.blank_count).to eq 1
  end

  it '空のファイルは、エラーにする' do
    expect { described_class.read(write_file('in.csv', '')) }.to raise_error(Csvtool::Error, /見出しの行がありません/)
  end

  it '「"」が閉じていないときは、エラーにする' do
    file = write_file('in.csv', "A,B\n\"1,2\n")
    expect { described_class.read(file) }.to raise_error(Csvtool::Error, /CSV の形式が正しくありません/)
  end
end
