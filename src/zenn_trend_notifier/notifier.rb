require 'net/http'
require 'uri'
require 'json'

module ZennTrendNotifier
  class Notifier
    def initialize(webhook_url:, timeout: 5)
      @webhook_url = webhook_url
      @timeout = timeout
    end

    def notify(articles)
      list = Array(articles).compact
      return if list.empty?

      message = build_message(list)
      post_to_slack(message)
    end

    private

    def build_message(articles)
      lines = articles.map do |article|
        "• #{article.title}\n  #{article.url}"
      end.join("\n\n")

      header = "Zennトレンド（#{articles.size}件）です"
      "#{header}\n\n#{lines}"
    end

    def post_to_slack(message)
      uri = URI.parse(@webhook_url)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = @timeout
      http.read_timeout = @timeout

      req = Net::HTTP::Post.new(uri.request_uri)
      req['Content-Type'] = 'application/json'
      req.body = { text: message }.to_json

      resp = http.request(req)

      unless resp.is_a?(Net::HTTPSuccess)
        puts "Slack notification failed: #{resp.code} #{resp.body}"
      end
    rescue StandardError => e
      puts "Slack notification error: #{e.class}: #{e.message}"
    end
  end
end
