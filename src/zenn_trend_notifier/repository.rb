require 'aws-sdk-dynamodb'

module ZennTrendNotifier
  class Repository
    def initialize(table_name:, dynamodb_client: Aws::DynamoDB::Client.new)
      @table_name = table_name
      @ddb = dynamodb_client
    end

    def fetch_existing_ids(article_ids)
      return [] if article_ids.empty?

      keys = article_ids.map { |id| { 'article_id' => id } }

      resp = @ddb.batch_get_item(
        request_items: {
          @table_name => {
            keys: keys,
            projection_expression: 'article_id'
          }
        }
      )

      items = resp.responses[@table_name] || []
      items.map { |item| item['article_id'] }
    end

    def filter_new_articles(articles)
      ids = articles.map { |a| a.respond_to?(:url) ? a.url : a[:url] }.compact
      existing_ids = fetch_existing_ids(ids)
      articles.reject do |article|
        article_id = article.respond_to?(:url) ? article.url : article[:url]
        existing_ids.include?(article_id)
      end
    end

    def save_articles(articles)
      return if articles.empty?

      requests = articles.map do |article|
        {
          put_request: {
            item: {
              'article_id' => article[:article_id],
              'title' => article[:title],
              'notified_at' => article[:notified_at]
            }
          }
        }
      end

      @ddb.batch_write_item(
        request_items: {
          @table_name => requests
        }
      )
    end
  end
end
