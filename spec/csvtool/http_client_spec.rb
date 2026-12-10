# frozen_string_literal: true

RSpec.describe Csvtool::HttpClient do
  subject(:client) { described_class.new(sleeper: ->(seconds) { waits << seconds }) }

  let(:waits) { [] }
  let(:url) { 'https://books.toscrape.com/' }

  it 'ツール名が分かる User-Agent を付ける' do
    stub_request(:get, url)
    client.get(url)
    expect(WebMock).to have_requested(:get, url).with(headers: { 'User-Agent' => /\Acsvtool/ })
  end

  it '2回目の取得からは、1秒以上あける' do
    stub_request(:get, url)
    3.times { client.get(url) }
    expect(waits).to eq [1, 1]
  end

  it '5xx は、間隔をあけて再試行する' do
    stub_request(:get, url).to_return({ status: 503 }, { status: 500 }, { body: 'ok' })
    expect(client.get(url).body).to eq 'ok'
    expect(waits).to eq [1, 1]
  end

  [Errno::ECONNREFUSED, SocketError, Net::ReadTimeout, EOFError, OpenSSL::SSL::SSLError].each do |error|
    it "#{error} は、2回再試行してからエラーにする" do
      stub_request(:get, url).to_raise(error)
      expect { client.get(url) }.to raise_error(Csvtool::Error, /取得できませんでした.*再試行 2 回/)
      expect(WebMock).to have_requested(:get, url).times(3)
    end
  end

  it '4xx は再試行しない' do
    stub_request(:get, url).to_return(status: 404)
    expect(client.get(url).code).to eq '404'
    expect(WebMock).to have_requested(:get, url).once
  end
end
