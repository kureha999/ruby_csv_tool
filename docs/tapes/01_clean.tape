# 実行: vhs docs/tapes/01_clean.tape(リポジトリの一番上のフォルダで)
Output docs/images/01_clean.gif
Source docs/tapes/setup.tape
Set Height 880

Hide
Type "rm -f output/customers_clean*.csv && clear" Enter
Sleep 500ms
Show

Type "# 加工前: 表記がばらばらの顧客一覧(Shift_JIS)" Enter
Type "iconv -f CP932 -t UTF-8 samples/customers.csv | head -n 8" Enter
Sleep 4s
Enter
Type "# 整える" Enter
Type "bin/csvtool clean samples/customers.csv -o output/customers_clean.csv \" Enter
Type "  --date 登録日 --phone 電話番号 --unique メールアドレス" Enter
Wait+Screen /一覧 →/
Sleep 4s
Enter
Type "# 加工後: 日付・電話番号・カナがそろい、重複した C005 は別の一覧へ" Enter
Type "head -n 7 output/customers_clean.csv" Enter
Sleep 2s
Screenshot docs/images/01_clean.png
Sleep 5s
