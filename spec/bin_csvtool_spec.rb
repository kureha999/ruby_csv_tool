# frozen_string_literal: true

# bin/csvtool を実際に起動し、出力ファイル、表示、終了コードを確かめる
RSpec.describe 'bin/csvtool' do # rubocop:disable RSpec/DescribeClass
  let(:customers) { File.join(Helpers::ROOT, 'samples/customers.csv') }
  let(:sales) { File.join(Helpers::ROOT, 'samples/sales.csv') }
  let(:clean_options) { %w[--date 登録日 --phone 電話番号 --unique メールアドレス] }

  describe 'clean' do
    it 'サンプルの顧客一覧を整え、要確認の一覧も書き出す' do
      out, err, code = run_csvtool('clean', customers, '-o', 'out.csv', *clean_options)
      expect([err, code]).to eq ['', 0]
      expect(out).to include('入力:   30 行', '出力:   27 行', '重複:   3 行', '要確認: 5 件')
      expect(read_csv('out.csv')[1]).to eq ['C001', '架空　太郎', 'カクウ タロウ', '㈱サンプル商店', '09000000001', 'taro@example.com',
                                            '2026-01-05']
      expect(read_csv('out_review.csv').size).to eq 9
    end

    it '要確認の一覧に、行番号、理由、元の行の値を書く' do
      write_file('in.csv', "氏名,登録日\nA,2026/2/30\n")
      run_csvtool('clean', 'in.csv', '-o', 'out.csv', '--date', '登録日')
      expect(read_csv('out_review.csv')).to eq [
        %w[行番号 区分 対象の列 理由 元の氏名 元の登録日],
        %w[2 要確認 登録日 日付として読めないか、存在しない日付です A 2026/2/30]
      ]
    end

    it '入力ファイルを変えない' do
      before = File.binread(customers)
      run_csvtool('clean', customers, '-o', 'out.csv', *clean_options)
      expect(File.binread(customers)).to eq before
    end

    it '要確認の一覧と同じ名前のファイルがあるときも止まる' do
      write_file('out_review.csv', '前の結果')
      _, err, code = run_csvtool('clean', customers, '-o', 'out.csv')
      expect(code).to eq 1
      expect(err).to include 'out_review.csv'
      expect(files_in_folder).to eq ['out_review.csv']
    end

    it '日本語の環境でなくても動く' do
      _, err, code = run_csvtool('clean', customers, '-o', 'out.csv', *clean_options, env: { 'LC_ALL' => 'C' })
      expect([err, code]).to eq ['', 0]
    end
  end

  describe 'summary' do
    it 'サンプルの売上一覧を集計し、表と CSV を出す' do
      out, err, code = run_csvtool('summary', sales, '-o', 'out.csv', *%w[--group-by 商品分類 --sum 金額 --month 注文日])
      expect([err, code]).to eq ['', 0]
      expect(out).to include('入力: 100 行 / 集計: 96 行', '集計から除いた行: 4 行', '19 行目: 金額「未定」')
      expect(read_csv('out.csv').first).to eq %w[月 商品分類 件数 金額の合計]
      expect(read_csv('out.csv').drop(1).sum { |row| row[2].to_i }).to eq 96
    end
  end

  describe 'エラー' do
    {
      'ファイルがない' => [%w[clean none.csv -o out.csv], /ファイルが見つかりません: none.csv/],
      '列名が違う' => [%w[clean in.csv -o out.csv --date 日付], /「日付」という列が見つかりません.*この CSV の列: 氏名/m],
      '出力先がない' => [%w[clean in.csv], /出力先\(-o\) を指定してください/],
      '入力と出力が同じ' => [%w[clean in.csv -o in.csv --force], /出力先が入力ファイルと同じです/],
      '集計する列がない' => [%w[summary in.csv -o out.csv], /--group-by\) を指定してください/],
      '知らないコマンド' => [%w[convert in.csv], /「convert」というコマンドはありません/],
      '知らないオプション' => [%w[clean in.csv --dates 氏名], /使えないオプションです: --dates/],
      '知らない文字コード' => [%w[clean in.csv --encoding euc-jp], /オプションの値が正しくありません: --encoding euc-jp/],
      'ページ数が 0' => [%w[collect -o out.csv --pages 0], /1 以上の数/],
      'ページ数が数字ではない' => [%w[collect -o out.csv --pages abc], /オプションの値が正しくありません: --pages abc/]
    }.each do |name, (arguments, message)|
      it "「#{name}」のエラーは、日本語で原因を表示し、終了コード 1 で終わる" do
        write_file('in.csv', "氏名\nA\n")
        out, err, code = run_csvtool(*arguments)
        expect([out, code]).to eq ['', 1]
        expect(err).to match(/\Aエラー: .*#{message}/m)
        expect(err).not_to match(/\.rb:\d+/)
        expect(files_in_folder).to eq ['in.csv']
      end
    end
  end

  [[], %w[clean], %w[summary], %w[collect]].each do |command|
    it "#{['csvtool', *command].join(' ')} --help を日本語で表示する" do
      out, _, code = run_csvtool(*command, '--help')
      expect(code).to eq 0
      expect(out).to include '使い方: bin/csvtool'
    end
  end
end
