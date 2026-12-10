# frozen_string_literal: true

RSpec.describe Csvtool::BookCollector do
  subject(:collector) { described_class.new(client:, clock:) }

  let(:waits) { [] }
  let(:client) { Csvtool::HttpClient.new(sleeper: ->(seconds) { waits << seconds }) }
  let(:clock) { class_double(Time, now: Time.new(2026, 1, 5, 9, 30, 0)) }
  let(:site) { 'https://books.toscrape.com/' }
  let(:second_page) { "#{site}catalogue/page-2.html" }

  before do
    stub_request(:get, "#{site}robots.txt").to_return(status: 404)
    stub_request(:get, site).to_return(body: fixture('page1.html'))
    stub_request(:get, second_page).to_return(body: fixture('page2.html'))
  end

  it '省略されていない書名、価格、在庫、評価、URL、取得日時を集める' do
    expect(collector.collect(1).first).to eq [
      'A Very Long Sample Title', '£51.77', 'In stock', 3,
      'https://books.toscrape.com/catalogue/long_1/index.html', '2026-01-05 09:30:00'
    ]
  end

  it '「次へ」のリンクをたどり、最後のページで終わる' do
    books = collector.collect(5)
    expect(books.size).to eq 3
    expect(books.last[4]).to eq 'https://books.toscrape.com/catalogue/last_3/index.html'
    expect(waits).to eq [1, 1]
  end

  it '指定したページ数で止まる' do
    expect(collector.collect(1).size).to eq 2
    expect(WebMock).not_to have_requested(:get, second_page)
  end

  %w[=1+1 +1 -1 @SUM(A1)].each do |title|
    it "「#{title}」という書名は、数式にならないように ' を付ける" do
      stub_request(:get, site).to_return(body: fixture('page1.html').gsub('=1+1', title))
      expect(collector.collect(1)[1][0]).to eq "'#{title}"
    end
  end

  describe 'robots.txt' do
    it '禁止されているページは取得しない' do
      stub_request(:get, "#{site}robots.txt").to_return(body: "User-agent: *\nDisallow: /\n")
      expect { collector.collect(1) }.to raise_error(Csvtool::Error, /robots.txt で取得が禁止/)
      expect(WebMock).not_to have_requested(:get, site)
    end

    it 'サーバーのエラーで読めないときは、ページを取得しない' do
      stub_request(:get, "#{site}robots.txt").to_return(status: 503)
      expect { collector.collect(1) }.to raise_error(Csvtool::Error, /取得できませんでした/)
      expect(WebMock).not_to have_requested(:get, site)
    end

    it 'Crawl-delay が1秒より長ければ、その間隔をあける' do
      stub_request(:get, "#{site}robots.txt").to_return(body: "User-agent: *\nCrawl-delay: 5\n")
      collector.collect(2)
      expect(waits).to eq [5, 5]
    end
  end

  describe 'ページの構成が変わったとき' do
    {
      '本の一覧' => 'product_pod',
      '書名' => 'title=',
      '価格' => 'price_color',
      '在庫' => 'availability',
      '評価' => 'star-rating',
      '「次へ」のリンク' => 'class="next"'
    }.each do |name, removed|
      it "#{name}が見つからなければ、エラーにする" do
        stub_request(:get, site).to_return(body: fixture('page1.html').gsub(removed, 'data-changed='))
        expect { collector.collect(2) }.to raise_error(Csvtool::Error, /\A#{name}が見つかりません.*構成が変わった可能性/m)
      end
    end
  end

  it '「次へ」が別のサイトを指していたら、取得しない' do
    stub_request(:get, site).to_return(body: fixture('page1.html').sub('catalogue/page-2', 'https://example.com/page-2'))
    expect { collector.collect(2) }.to raise_error(Csvtool::Error, /別のサイト/)
  end
end
