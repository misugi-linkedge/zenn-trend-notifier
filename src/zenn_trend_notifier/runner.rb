require 'time'
require_relative 'config_loader'
require_relative 'rss_client'
require_relative 'rss_parser'
require_relative 'repository'
require_relative 'notifier'
require_relative 'article'

module ZennTrendNotifier
  class Runner
    def self.call(event:, context:)
      new.call(event: event, context: context)
    end

    def initialize(
      config_loader: ConfigLoader,
      rss_client: RssClient.new,
      rss_parser: RssParser,
      repository_factory: ->(table_name) { Repository.new(table_name: table_name) },
      notifier_factory: ->(webhook_url) { Notifier.new(webhook_url: webhook_url) },
      table_name: ENV['ARTICLE_TABLE_NAME']
    )
      @config_loader = config_loader
      @rss_client = rss_client
      @rss_parser = rss_parser
      @repository_factory = repository_factory
      @notifier_factory = notifier_factory
      @table_name = table_name
    end

    def call(event: nil, context: nil)
      config = @config_loader.load
      puts "Config loaded: feeds=#{config.feeds.map { |f| f['name'] || f[:name] }.join(', ')}"

      repo = @repository_factory.call(@table_name)
      notifier = @notifier_factory.call(config.slack_webhook_url)

      fetched = @rss_client.fetch_all(config.feeds)
      puts "RSS fetch: tried=#{config.feeds.size}, success=#{fetched.size}, failed=#{config.feeds.size - fetched.size}"

      parsed_articles = fetched.flat_map do |feed|
        @rss_parser.parse(feed_name: feed[:name], xml: feed[:xml]).map do |item|
          Article.new(
            title: item.title,
            url: item.link,
            published_at: item.published_at,
            feed_name: item.feed_name
          )
        end
      end
      puts "Parsed articles count: #{parsed_articles.size}"

      new_articles = repo.filter_new_articles(parsed_articles)
      puts "New articles after duplicate check: #{new_articles.size}"

      if new_articles.empty?
        puts 'No new articles to notify.'
        return
      end

      puts "Notifying #{new_articles.size} articles"
      notifier.notify(new_articles)

      payloads = new_articles.map do |article|
        {
          article_id: article.url,
          title: article.title,
          notified_at: Time.now.iso8601
        }
      end
      repo.save_articles(payloads)
      puts "Saved #{payloads.size} notified articles to DynamoDB."
    rescue StandardError => e
      puts "Runner error: #{e.class}: #{e.message}"
      raise
    end

  end
end
