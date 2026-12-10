# frozen_string_literal: true

require 'net/http'
require 'openssl'

module Csvtool
  # 相手のサイトに負荷をかけないように、間隔をあけて1件ずつ取得する
  class HttpClient
    AGENT_NAME = 'csvtool'
    USER_AGENT = "#{AGENT_NAME}/#{VERSION} (Ruby CSV tool sample)".freeze
    TIMEOUT_SECONDS = 10
    MAX_RETRIES = 2
    NETWORK_ERRORS = [SocketError, SystemCallError, Timeout::Error, IOError,
                      OpenSSL::SSL::SSLError, Net::ProtocolError, Net::HTTPBadResponse].freeze

    attr_accessor :interval

    # sleeper は待つ処理。テストでは、実際に待たないものに差し替える
    def initialize(sleeper: ->(seconds) { sleep(seconds) })
      @sleeper = sleeper
      @interval = 1
      @requested = false
    end

    # 通信エラーと 5xx は2回まで再試行する。それ以外の応答(404 など)はそのまま返す
    def get(url)
      problem = nil
      (1 + MAX_RETRIES).times do
        wait
        response = request(URI(url))
        return response unless response.is_a?(Net::HTTPServerError)

        problem = "サーバーのエラー #{response.code}"
      rescue *NETWORK_ERRORS => e
        problem = "通信エラー #{e.class}"
      end
      raise Error, "ページを取得できませんでした: #{url}(#{problem}、再試行 #{MAX_RETRIES} 回)\n" \
                   'インターネットの接続を確認し、時間をおいてもう一度実行してください。'
    end

    private

    # 再試行も含めて、2回目からは必ず間隔をあける
    def wait
      @sleeper.call(interval) if @requested
      @requested = true
    end

    def request(uri)
      # max_retries: 0 は、net/http が間隔をあけずに自動で再試行するのを止めるため
      options = { use_ssl: uri.scheme == 'https', max_retries: 0,
                  open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS }
      Net::HTTP.start(uri.host, uri.port, options) do |http|
        http.get(uri.request_uri, 'User-Agent' => USER_AGENT)
      end
    end
  end
end
