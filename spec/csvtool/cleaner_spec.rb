# frozen_string_literal: true

RSpec.describe Csvtool::Cleaner do
  def clean(text, **)
    described_class.new(table(text), **).run
  end

  it '日付と電話番号をそろえる' do
    result = clean("氏名,電話,登録日\n 架空　太郎 ,090-0000-0001,2026/1/5\n", dates: ['登録日'], phones: ['電話'])
    expect(result.rows).to eq [%w[架空　太郎 09000000001 2026-01-05]]
    expect(result.issues).to be_empty
  end

  it '直せない値は元の値のまま残し、行番号と理由を記録する' do
    result = clean("登録日\n2026/1/5\n ２０２６/2/30\n", dates: ['登録日'])
    expect(result.rows).to eq [['2026-01-05'], [' ２０２６/2/30']]
    expect(result.issues.first).to have_attributes(kind: '要確認', column: '登録日', reason: /存在しない日付/)
    expect(result.issues.first.row.number).to eq 3
  end

  it '空欄は、要確認にしない' do
    result = clean("電話,登録日\n,\n", dates: ['登録日'], phones: ['電話'])
    expect(result.rows).to eq [['', '']]
    expect(result.issues).to be_empty
  end

  describe '重複' do
    it '整えた後の値で比べ、最初の1行を残す' do
      result = clean("番号,メール\n1,a@example.com\n2, ａ@example.com\n3,b@example.com\n", uniques: ['メール'])
      expect(result.rows.map(&:first)).to eq %w[1 3]
      expect(result.issues.first).to have_attributes(kind: '重複', reason: /2 行目と同じ値/)
      expect(result.issues.first.row.fields).to eq ['2', ' ａ@example.com']
    end

    it '空欄どうしは重複と見なさない' do
      result = clean("番号,メール\n1,\n2,\n3,　\n", uniques: ['メール'])
      expect(result.rows.size).to eq 3
    end

    it '列を2つ指定したときは、両方が同じ行だけを重複と見なす' do
      result = clean("氏名,電話\nA,1\nA,2\nA,1\n", uniques: %w[氏名 電話])
      expect(result.rows).to eq [%w[A 1], %w[A 2]]
    end

    it '列を指定しなければ、同じ行も除かない' do
      expect(clean("氏名\nA\nA\n").rows.size).to eq 2
    end
  end

  it '列の数が見出しと違う行は、何も変えずに残して要確認にする' do
    result = clean("氏名,登録日\nA,2026/1/5,余分\n", dates: ['登録日'])
    expect(result.rows).to eq [%w[A 2026/1/5 余分]]
    expect(result.issues.first.reason).to include '見出し 2 列、この行 3 列'
  end

  it '存在しない列名は、使える列名を付けてエラーにする' do
    expect { clean("氏名,登録日\n", dates: ['日付']) }
      .to raise_error(Csvtool::Error, /「日付」という列が見つかりません.*氏名、登録日/m)
  end

  it '同じ名前の列が2つあるときは、エラーにする' do
    expect { clean("日付,日付\n", dates: ['日付']) }.to raise_error(Csvtool::Error, /2つあります/)
  end
end
