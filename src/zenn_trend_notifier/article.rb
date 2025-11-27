module ZennTrendNotifier
  Article = Struct.new(
    :title,
    :url,
    :published_at,
    :feed_name,
    keyword_init: true
  )
end

