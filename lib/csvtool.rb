# frozen_string_literal: true

module Csvtool
  VERSION = '1.0.0'

  # 利用者に原因と直し方を伝えるためのエラー。CLI が受け取り、メッセージだけを表示する
  class Error < StandardError; end
end

require_relative 'csvtool/normalizer'
require_relative 'csvtool/csv_table'
require_relative 'csvtool/csv_reader'
require_relative 'csvtool/output_files'
require_relative 'csvtool/text_table'
require_relative 'csvtool/cleaner'
require_relative 'csvtool/summarizer'
require_relative 'csvtool/http_client'
require_relative 'csvtool/robots_txt'
require_relative 'csvtool/book_collector'
require_relative 'csvtool/commands/base'
require_relative 'csvtool/commands/clean'
require_relative 'csvtool/commands/summary'
require_relative 'csvtool/commands/collect'
require_relative 'csvtool/cli'
