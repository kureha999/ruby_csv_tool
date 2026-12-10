# frozen_string_literal: true

RSpec.describe Csvtool::RobotsTxt do
  def robots(text)
    described_class.new(text, 'csvtool')
  end

  it '全員あての Disallow に従う' do
    rules = robots("User-agent: *\nDisallow: /private/ # 非公開\n")
    expect(rules.allowed?('/private/a.html')).to be false
    expect(rules.allowed?('/catalogue/a.html')).to be true
  end

  it '自分の名前あての指定があれば、そちらに従う' do
    rules = robots("User-agent: *\nDisallow:\n\nUser-agent: other\nUser-agent: CsvTool\nDisallow: /\n")
    expect(rules.allowed?('/')).to be false
  end

  it '当てはまる指定のうち、いちばん長いものに従う' do
    rules = robots("User-agent: *\nDisallow: /a/\nAllow: /a/open/\n")
    expect(rules.allowed?('/a/open/1')).to be true
    expect(rules.allowed?('/a/1')).to be false
  end

  it '「*」と「$」を使った指定を読める' do
    rules = robots("User-agent: *\nDisallow: /*.pdf$\n")
    expect(rules.allowed?('/files/a.pdf')).to be false
    expect(rules.allowed?('/files/a.pdf.html')).to be true
  end

  it '中身が空なら、すべて許可と見なす' do
    expect(robots('').allowed?('/')).to be true
  end

  it 'Crawl-delay を読む' do
    expect(robots("User-agent: *\nCrawl-delay: 5\n").crawl_delay).to eq 5
  end
end
