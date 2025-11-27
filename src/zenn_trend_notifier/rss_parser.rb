require 'rexml/document'
require 'rexml/xpath'
require 'time'

module ZennTrendNotifier
  class RssParser
    ParsedItem = Struct.new(
      :title,
      :link,
      :published_at,
      :feed_name,
      keyword_init: true
    )

    def self.parse(feed_name:, xml:)
      doc = REXML::Document.new(xml)
      items = REXML::XPath.match(doc, '//item')

      items.map do |item|
        title = item.elements['title']&.text.to_s
        link  = item.elements['link']&.text.to_s

        pub_date_text = item.elements['pubDate']&.text || item.elements['dc:date']&.text
        published_at =
          if pub_date_text
            Time.parse(pub_date_text)
          else
            Time.now
          end

        ParsedItem.new(
          title: title,
          link: link,
          published_at: published_at,
          feed_name: feed_name
        )
      end
    end
  end
end
