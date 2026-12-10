# 実行: vhs docs/tapes/03_collect.tape(リポジトリの一番上のフォルダで)
Output docs/images/03_collect.gif
Source docs/tapes/setup.tape
# 長い URL が折り返さないように、横幅を広げる
Set Width 1600
Set FontSize 18
Set Height 480

Hide
Type "rm -f output/books.csv && clear" Enter
Sleep 500ms
Show

Type "bin/csvtool collect -o output/books.csv --pages 3" Enter
Wait+Screen@40s /合計 \d+ 件/
Sleep 2s
Enter
Type "# できた CSV の先頭" Enter
Type "head -n 4 output/books.csv" Enter
Sleep 2s
Screenshot docs/images/03_collect.png
Sleep 5s
