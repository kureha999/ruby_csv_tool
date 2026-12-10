# 実行: vhs docs/tapes/04_rspec.tape(リポジトリの一番上のフォルダで)
Output output/04_rspec.gif
Source docs/tapes/setup.tape
Set Height 600

Type "bundle exec rspec" Enter
Wait+Screen@60s /examples, /
Sleep 1s
Enter
Type "bundle exec rubocop" Enter
Wait+Screen@60s /files inspected/
Sleep 1s
Screenshot docs/images/04_rspec.png
Sleep 1s
