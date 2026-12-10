# frozen_string_literal: true

module Csvtool
  # robots.txt を読み、取得してよいページかを判定する
  class RobotsTxt
    RULES = %w[allow disallow crawl-delay].freeze

    def initialize(text, agent)
      groups = parse(text)
      # 自分の名前あての指定があればそれに従い、なければ全員あて(*)に従う
      @rules = groups[agent.downcase] || groups['*'] || []
    end

    # 当てはまる指定のうち、いちばん長いものに従う。同じ長さなら許可を優先する
    def allowed?(path)
      matched = @rules.select { |key, value| key != 'crawl-delay' && !value.empty? && pattern(value).match?(path) }
      key, = matched.max_by { |name, value| [value.length, name == 'allow' ? 1 : 0] }
      key != 'disallow'
    end

    # 取得の間隔の指定(秒)。なければ 0
    def crawl_delay
      @rules.filter_map { |key, value| value.to_f if key == 'crawl-delay' }.max || 0
    end

    private

    # { 'ユーザーエージェント名' => [['disallow', '/private/'], ...] } の形にする
    def parse(text)
      groups = {}
      blocks(text).each do |agents, rules|
        agents.each { |agent| groups[agent] = groups.fetch(agent, []) + rules }
      end
      groups
    end

    # 「User-agent の行」と「その後に続く指定の行」を1組として読む
    def blocks(text)
      blocks = []
      text.each_line do |line|
        key, value = split(line)
        if key == 'user-agent'
          blocks << [[], []] if blocks.empty? || blocks.last[1].any?
          blocks.last[0] << value.downcase
        elsif RULES.include?(key) && blocks.any?
          blocks.last[1] << [key, value]
        end
      end
      blocks
    end

    def split(line)
      key, value = line.sub(/#.*/, '').split(':', 2)
      [key.to_s.strip.downcase, value.to_s.strip]
    end

    # robots.txt の「*」は任意の文字列、末尾の「$」は URL の終わりを表す
    def pattern(value)
      Regexp.new("\\A#{Regexp.escape(value).gsub('\*', '.*').sub(/\\\$\z/, '\z')}")
    end
  end
end
