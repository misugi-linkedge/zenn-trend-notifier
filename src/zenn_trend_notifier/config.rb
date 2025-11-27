module ZennTrendNotifier
  Config = Struct.new(
    :feeds,
    :slack_webhook_url,
    keyword_init: true
  )
end
