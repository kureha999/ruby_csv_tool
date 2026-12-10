# 実行: vhs docs/tapes/02_summary.tape(リポジトリの一番上のフォルダで)
Output output/02_summary.gif
Source docs/tapes/setup.tape
Set Height 940

Hide
Type "rm -f output/sales_summary.csv && clear" Enter
Sleep 500ms
Show

Type "head -n 5 samples/sales.csv" Enter
Sleep 500ms
Enter
Type "bin/csvtool summary samples/sales.csv -o output/sales_summary.csv \" Enter
Type "  --group-by 商品分類 --sum 金額 --month 注文日" Enter
Wait+Screen /集計結果 →/
Sleep 1s
Screenshot docs/images/02_summary.png
Sleep 1s
