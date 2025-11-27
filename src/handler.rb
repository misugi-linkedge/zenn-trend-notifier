require_relative 'zenn_trend_notifier/runner'

def main(event:, context:)
  ZennTrendNotifier::Runner.call(event: event, context: context)
end

