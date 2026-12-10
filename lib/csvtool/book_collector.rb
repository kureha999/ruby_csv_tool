# frozen_string_literal: true

require 'nokogiri'

module Csvtool
  # 練習用サイト Books to Scrape の一覧ページから、本の情報を集める
  class BookCollector
    SITE = 'https://books.toscrape.com/'
    HEADERS = %w[書名 価格 在庫 評価 商品ページのURL 取得日時].freeze
    RATINGS = { 'One' => 1, 'Two' => 2, 'Three' => 3, 'Four' => 4, 'Five' => 5 }.freeze

    def initialize(client: HttpClient.new, clock: Time)
      @client = client
      @clock = clock
    end

    # 1ページ取得するたびに、ページ番号とそのページの件数をブロックに渡す
    def collect(pages)
      @robots = load_robots
      @client.interval = [@client.interval, @robots.crawl_delay].max
      books = []
      url = SITE
      1.upto(pages) do |number|
        document = fetch(url)
        found = parse_books(document, url)
        books.concat(found)
        yield number, found.size if block_given?
        break if number == pages || last_page?(document)

        url = next_url(document, url)
      end
      books
    end

    private

    # robots.txt がない(4xx)サイトは、取得の制限がないものとして扱う。
    # サーバーのエラーで読めないときは、HttpClient がエラーにするので取得しない
    def load_robots
      url = URI.join(SITE, '/robots.txt').to_s
      response = @client.get(url)
      case response
      when Net::HTTPSuccess then RobotsTxt.new(utf8(response.body), HttpClient::AGENT_NAME)
      when Net::HTTPClientError then RobotsTxt.new('', HttpClient::AGENT_NAME)
      else raise Error, "robots.txt を確認できないため、取得をやめました: #{url}(応答 #{response.code})"
      end
    end

    def fetch(url)
      raise Error, "robots.txt で取得が禁止されているため、取得をやめました: #{url}" unless @robots.allowed?(URI(url).request_uri)

      response = @client.get(url)
      unless response.is_a?(Net::HTTPSuccess)
        raise Error, "ページを取得できませんでした: #{url}(応答 #{response.code})\nサイトの URL が変わった可能性があります。"
      end

      Nokogiri::HTML(utf8(response.body), nil, 'UTF-8')
    end

    def utf8(body)
      body.to_s.dup.force_encoding(Encoding::UTF_8).scrub
    end

    def parse_books(document, url)
      articles = document.css('article.product_pod')
      structure_changed!('本の一覧', url) if articles.empty?

      collected_at = @clock.now.strftime('%Y-%m-%d %H:%M:%S')
      articles.map { |article| [*parse_book(article, url), collected_at] }
    end

    def parse_book(article, url)
      # 画面の書名は「A Light in the ...」と省略されるので、全文が入っている title 属性を使う
      title = read(article, 'h3 a/@title', '書名', url)
      price = read(article, '.price_color', '価格', url)
      stock = read(article, '.availability', '在庫', url)
      rating_class = read(article, '.star-rating/@class', '評価', url) # 例: "star-rating Three"
      rating = RATINGS[rating_class.split.last] || structure_changed!('評価', url)
      link = URI.join(url, read(article, 'h3 a/@href', '商品ページのURL', url)).to_s
      [safe_text(title), safe_text(price), safe_text(stock), rating, safe_text(link)]
    end

    # 要素の文字を返す。「/@title」のように書くと、その属性の値を返す
    def read(article, selector, name, url)
      css, attribute = selector.split('/@')
      element = article.at_css(css)
      value = attribute ? element&.attr(attribute) : element&.text
      structure_changed!(name, url) if value.to_s.strip.empty?
      value.strip
    end

    # = + - @ で始まる文字列は、表計算ソフトが数式として実行しないように、先頭に ' を付ける
    def safe_text(value)
      value.sub(/\A(?=[=+\-@])/, "'")
    end

    # 「Page 50 of 50」のように、いまのページと全体のページ数が同じなら最後のページ
    def last_page?(document)
      current, total = document.at_css('.pager .current')&.text.to_s.scan(/\d+/)
      !current.nil? && current == total
    end

    def next_url(document, url)
      href = document.at_css('.pager .next a')&.[]('href')
      structure_changed!('「次へ」のリンク', url) if href.nil?

      next_page = URI.join(url, href).to_s
      raise Error, "「次へ」のリンクが別のサイトを指しているため、取得をやめました: #{next_page}" unless next_page.start_with?(SITE)

      next_page
    end

    def structure_changed!(name, url)
      raise Error, "#{name}が見つかりません: #{url}\n" \
                   'ページの構成が変わった可能性があります。CSV は作っていません。読み取る場所(book_collector.rb)の見直しが必要です。'
    end
  end
end
