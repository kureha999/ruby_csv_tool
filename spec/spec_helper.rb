# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'stringio'
require 'tmpdir'
require 'webmock/rspec'
require_relative '../lib/csvtool'
require_relative 'support/helpers'

# テストからは外部に通信しない。WebMock に登録していない URL を開くとエラーになる
WebMock.disable_net_connect!

RSpec.configure do |config|
  config.include Helpers
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  # テストごとに空のフォルダを作り、終わったら消す
  config.around do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      example.run
    end
  end
end
