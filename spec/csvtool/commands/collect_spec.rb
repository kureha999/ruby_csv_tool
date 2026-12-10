# frozen_string_literal: true

# 外部に通信しないように、collect だけは同じプロセスの中で動かして確かめる
RSpec.describe Csvtool::Commands::Collect do
  subject(:command) { described_class.new(out:, collector:) }

  let(:out) { StringIO.new }
  let(:collector) { Csvtool::BookCollector.new(client: Csvtool::HttpClient.new(sleeper: ->(_) {})) }
  let(:site) { 'https://books.toscrape.com/' }

  before do
    stub_request(:get, "#{site}robots.txt").to_return(status: 404)
    stub_request(:get, site).to_return(body: fixture('page1.html'))
    stub_request(:get, "#{site}catalogue/page-2.html").to_return(body: fixture('page2.html'))
  end

  it '集めた一覧を CSV に書き出す' do
    command.run(['-o', path('books.csv')])
    expect(read_csv('books.csv').map(&:first)).to eq ['書名', 'A Very Long Sample Title', "'=1+1", 'Last Book']
    expect(out.string).to include '合計 3 件'
  end

  it '途中のページで失敗したら、CSV を作らない' do
    stub_request(:get, "#{site}catalogue/page-2.html").to_timeout
    expect { command.run(['-o', path('books.csv')]) }.to raise_error(Csvtool::Error, /通信エラー/)
    expect(files_in_folder).to be_empty
  end

  it 'ページの構成が変わっていたら、CSV を作らない' do
    stub_request(:get, site).to_return(body: '<html><body>リニューアルしました</body></html>')
    expect { command.run(['-o', path('books.csv')]) }.to raise_error(Csvtool::Error, /構成が変わった可能性/)
    expect(files_in_folder).to be_empty
  end

  it '出力先に同じ名前のファイルがあれば、通信する前に止まる' do
    write_file('books.csv', '前の結果')
    expect { command.run(['-o', path('books.csv')]) }.to raise_error(Csvtool::Error, /--force/)
    expect(WebMock).not_to have_requested(:any, /.*/)
  end
end
