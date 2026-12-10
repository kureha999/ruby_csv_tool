# frozen_string_literal: true

RSpec.describe Csvtool::OutputFiles do
  it '初期値では BOM を付け、フォルダがなければ作る' do
    described_class.new([path('new/out.csv')]).write([%w[列], ['値']])
    expect(File.binread(path('new/out.csv'))).to eq "﻿列\n値\n".b
  end

  it 'BOM なしでも書ける' do
    described_class.new([path('out.csv')], bom: false).write([%w[列]])
    expect(File.binread(path('out.csv'))).to eq "列\n".b
  end

  it '同じ名前のファイルがあれば、上書きせずに止まる' do
    write_file('out.csv', '大事なデータ')
    expect { described_class.new([path('out.csv')]).write([%w[列]]) }.to raise_error(Csvtool::Error, /--force/)
    expect(File.read(path('out.csv'))).to eq '大事なデータ'
    expect(files_in_folder).to eq ['out.csv']
  end

  it 'force のときだけ上書きする' do
    write_file('out.csv', '古い結果')
    described_class.new([path('out.csv')], force: true).write([%w[新しい結果]])
    expect(read_csv('out.csv')).to eq [%w[新しい結果]]
  end

  it 'force でも、入力ファイルは上書きしない' do
    input = write_file('in.csv', '元のデータ')
    files = described_class.new([path('./in.csv')], input:, force: true)
    expect { files.write([%w[列]]) }.to raise_error(Csvtool::Error, /入力ファイルと同じ/)
    expect(File.read(input)).to eq '元のデータ'
  end

  it '途中で失敗したとき、どのファイルも残さず、前の結果も壊さない' do
    write_file('a.csv', '前の結果')
    broken_rows = Enumerator.new do |rows|
      rows << ['1行目']
      raise IOError, '途中で失敗'
    end
    files = described_class.new([path('a.csv'), path('b.csv')], force: true)
    expect { files.write([%w[列]], broken_rows) }.to raise_error(IOError)
    expect(files_in_folder).to eq ['a.csv']
    expect(File.read(path('a.csv'))).to eq '前の結果'
  end
end
