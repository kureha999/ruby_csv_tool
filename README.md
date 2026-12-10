# csvtool ― CSV の手直し・集計と、Web からのデータ収集を自動化するツール

表記がばらばらの CSV を1回のコマンドで整え、集計し、Web ページの一覧を CSV にまとめる、Ruby 製の小さなツールです。
直せない値や重複した行は黙って消さず、行番号と理由を付けて別の一覧に書き出します。

![clean を実行する様子。加工前は日付・電話番号・カナの書き方がばらばらの顧客一覧が、実行後は 2026-01-05、09000000001、全角カナにそろう。入力30行、出力27行、重複3行、要確認5件と表示される](docs/images/01_clean.gif)

> 個人開発のサンプルです。実際の業務での運用実績はありません。画面のデータはすべて架空です。

## こんな作業に使えます

- **顧客名簿の手直し**: 「2026/1/5」と「2026年1月5日」、全角と半角の電話番号が混ざった名簿を、手で直している
- **毎月の売上集計**: ネットショップの売上 CSV を、商品分類ごと・月ごとに Excel で数え直している
- **一覧のコピペ**: Web ページに並んだ商品名や価格を、1件ずつ表に写している
  (このサンプルの対象は練習用サイトだけです。ほかのサイトで使うには、サイトごとの調整と利用規約の確認が必要です)

## 3つの機能

### 1. clean: 表記がばらついた CSV を整える

```sh
bin/csvtool clean samples/customers.csv -o output/customers_clean.csv \
  --date 登録日 --phone 電話番号 --unique メールアドレス
```

![clean の実行画面。上から、加工前の CSV、実行結果の件数、加工後の CSV](docs/images/01_clean.png)

| 対象 | 変わること |
|---|---|
| 全部の列 | 前後の空白を除く。全角の英数字は半角に、半角カナは全角にする。「㈱」「①」「髙」などは変えない |
| `--date` の列 | `2026/1/5`、`2026年1月5日`、`2026-01-05` を `2026-01-05` にそろえる |
| `--phone` の列 | 数字だけにそろえる。先頭の 0 は残す |
| `--unique` の列 | 同じ値の行は、最初の1行だけを残す。空欄どうしは重複と見なさない |

直せない値は、元の値のまま残します。直せない値と重複で除いた行は、`customers_clean_review.csv` に書き出します(元の行の値も、すべて付きます)。

| 行番号 | 区分 | 対象の列 | 理由 | 元の顧客番号 | … |
|---|---|---|---|---|---|
| 6 | 重複 | メールアドレス | 2 行目と同じ値のため除きました | C005 | … |
| 7 | 要確認 | 登録日 | 日付として読めないか、存在しない日付です | C006 | … |

行番号は、表計算ソフトで元の CSV を開いたときの行番号です(見出しが1行目)。

### 2. summary: CSV を集計する

```sh
bin/csvtool summary samples/sales.csv -o output/sales_summary.csv \
  --group-by 商品分類 --sum 金額 --month 注文日
```

![summary の実行画面。月と商品分類ごとの件数と合計が表で並び、集計から除いた4行の行番号と理由が表示される](docs/images/02_summary.png)

- `1,200`、`¥1,200`、`£51.77` のような金額を読めます。
- 金額や日付として読めない行は集計から除き、行番号と理由を表示します。
- `--month` を付けなければ、分類ごとだけの集計になります。

### 3. collect: Web ページから一覧を集めて CSV にする

```sh
bin/csvtool collect -o output/books.csv --pages 3
```

![collect を実行する様子。1ページずつ、3ページ分の60件を集め、できた CSV の先頭を表示する](docs/images/03_collect.gif)

スクレイピングの練習用に公開されている [Books to Scrape](https://books.toscrape.com/) から、書名、価格、在庫、評価、商品ページの URL、取得日時を集めます。対象はこのサイトだけに固定しています。

<details>
<summary>できた CSV を静止画で見る</summary>

![collect の実行画面。60件を集めたあと、CSV の先頭に見出しと本3冊分の行が並ぶ](docs/images/03_collect.png)

</details>

## 動かし方

必要なもの: Ruby 3.4 以上、Bundler

```sh
git clone https://github.com/kureha999/ruby_csv_tool.git
cd ruby_csv_tool
bundle install

bin/csvtool --help          # コマンドの一覧
bin/csvtool clean --help    # clean の詳しい使い方
bin/csvtool clean samples/customers.csv -o output/customers_clean.csv \
  --date 登録日 --phone 電話番号 --unique メールアドレス
```

3つのコマンドに共通するオプション:

| オプション | 内容 |
|---|---|
| `-o`、`--output` | 結果を書き出す CSV(必須)。フォルダがなければ作る |
| `--force` | 出力先に同じ名前のファイルがあれば上書きする |
| `--no-bom` | BOM なしの UTF-8 で書き出す。初期値は、Excel で文字化けしない BOM 付き |

`clean` と `summary` は、入力が UTF-8 か Shift_JIS かを自動で判定します。`--encoding shift_jis` のように指定もできます。

## 工夫した点

**データを黙って消さない・変えない**

- 入力ファイルは上書きしない。`--force` を付けても、入力と同じファイルには書けない。
- 「2026/2/30」のような直せない値は、推測で直さずに元のまま残し、要確認の一覧に載せる。
- 列の数が見出しと違う行は、値が隣の列にずれている恐れがある。`clean` は変えずに残して要確認にし、`summary` は集計から除いて知らせる。
- 一時ファイルに書き終えてから名前を変えるので、途中で失敗しても書きかけのファイルが残らない。

**文字を変えすぎない**

- 文字をそろえる方法として知られる NFKC を全体にかけると、「㈱」が「(株)」に、「①」が「1」に変わる。半角カナの部分だけにかけて、ほかの文字を守っている。

**金額を正確に計算する**

- 小数の誤差が出ないように、`Float` ではなく `Rational`(分数)で足す。
- 円とポンドのように違う通貨が混ざっていたら、意味のない合計を出さずに止まる。

**相手のサイトに負荷をかけない**

- `robots.txt` に従い、1回ごとに1秒以上あけて、1ページずつ取得する。再試行のときも間隔をあける。
- ツール名が分かる User-Agent を付ける。
- 通信エラーとサーバーのエラー(5xx)の再試行は2回まで。
- ページの構成が変わって読み取れないときは、空の CSV を作らずに知らせる。
- 集めた文字列が `=` `+` `-` `@` で始まるときは、表計算ソフトで数式として実行されないように、先頭に `'` を付ける。

**エラーを日本語で伝える**

```
$ bin/csvtool clean samples/customers.csv -o output/a.csv --date 日付
エラー: 「日付」という列が見つかりません。
この CSV の列: 顧客番号、氏名、フリガナ、会社名、電話番号、メールアドレス、登録日
オプションの列名を、上のどれかに直してください。
```

## テストと CI

```sh
bundle exec rspec
bundle exec rubocop
```

RSpec は137件すべて成功、RuboCop の指摘は0件です(2026-12-10 に実行)。

![RSpec と RuboCop の実行画面。137 examples, 0 failures、31 files inspected, no offenses detected と表示される](docs/images/04_rspec.png)

- 文字コード、存在しない日付、重複、空欄、先頭の 0、存在しない列名、通信エラー、ページ構成の変化などを確かめています。
- `clean` と `summary` は、`bin/csvtool` を実際に起動して、出力ファイルと終了コードも確かめています。
- テストは外部に通信しません。`collect` のテストは、WebMock と自分で書いた小さな HTML を使います。
- GitHub Actions で、Push のたびに RSpec と RuboCop を Ruby 3.4 と 4.0 で実行します。

![GitHub Actions の成功画面。Status は Success で、Ruby 3.4 と Ruby 4.0 の両方に成功の印が付いている](docs/images/05_ci.png)

最新の結果は [Actions のページ](https://github.com/kureha999/ruby_csv_tool/actions)で見られます。

## フォルダの構成と使用技術

```
bin/csvtool              コマンドの入口
lib/csvtool/
  cli.rb                 サブコマンドを選び、エラーを日本語で表示する
  commands/              clean / summary / collect のオプションと、処理の流れ
  normalizer.rb          文字、日付、電話番号、金額を1つずつ整える
  csv_reader.rb          文字コードを判定して CSV を読む
  csv_table.rb           読み込んだ CSV(見出しと行)
  cleaner.rb             clean の処理
  summarizer.rb          summary の処理
  text_table.rb          画面に表示する表
  book_collector.rb      collect の処理
  http_client.rb         間隔をあけた取得と再試行
  robots_txt.rb          robots.txt の判定
  output_files.rb        安全な書き出し
samples/                 架空の顧客一覧(Shift_JIS、30行)と売上一覧(UTF-8、100行)
spec/                    テスト
docs/images/             画面の記録
docs/tapes/              画面を記録する台本(VHS)
docs/cover/              表紙の画像の元
```

- Ruby 3.4(標準ライブラリの net/http、optparse)
- csv、Nokogiri
- RSpec、WebMock、RuboCop(rubocop-rspec)
- GitHub Actions、[VHS](https://github.com/charmbracelet/vhs)(画面の記録)

画面は、`vhs docs/tapes/01_clean.tape` のように実行すると撮り直せます。

## 注意事項

- 個人開発のサンプルです。実際の業務での運用実績はありません。
- 開発には [Claude Code](https://claude.com/claude-code)(AI)を活用しました。
- サンプルデータの氏名、会社名、電話番号、メールアドレス、売上は、すべて架空です。
- 収集先は、スクレイピングの練習用サイトです。ほかのサイトで使うときは、利用規約と `robots.txt` の確認が必要です。
- 出力した CSV の電話番号には先頭の 0 が入っていますが、Excel でそのまま開くと、数値と見なされて 0 が表示されないことがあります。「データ」タブの「テキストまたは CSV から」で、列を「テキスト」として読み込んでください。
- CSV 全体をメモリに読み込みます。数百万行のような大きなファイルでの動作は確かめていません。
