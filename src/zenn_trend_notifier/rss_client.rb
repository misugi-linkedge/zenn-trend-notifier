require 'net/http'
require 'uri'

module ZennTrendNotifier
  class RssClient
    def initialize(timeout: 5)
      @timeout = timeout
    end

    # 単一フィードの RSS XML を取得する
    def fetch(url)
      uri = URI.parse(url)

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.open_timeout = @timeout
      http.read_timeout = @timeout

      request = Net::HTTP::Get.new(uri.request_uri)
      response = http.request(request)

      unless response.is_a?(Net::HTTPSuccess)
        raise "Failed to fetch RSS feed: #{url} (status: #{response.code})"
      end

      response.body
    end

    # 複数フィードを取得して name と XML のペアを返す
    # feeds: [{ "name" => "trend", "url" => "https://..." }, ...] もしくはシンボルキー
    def fetch_all(feeds)
      feeds.map do |feed|
        name = feed['name'] || feed[:name]
        url  = feed['url'] || feed[:url]

        begin
          body = fetch(url)
          { name: name, xml: body }
        rescue StandardError => e
          puts "RSS fetch failed for #{name}(#{url}): #{e.class}: #{e.message}"
          nil
        end
      end.compact
    end
  end
end

