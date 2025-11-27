require 'json'
require 'aws-sdk-ssm'
require_relative 'config'

module ZennTrendNotifier
  class ConfigLoader
    CONFIG_PARAM_ENV = 'CONFIG_PARAM_NAME'
    SLACK_WEBHOOK_PARAM_ENV = 'SLACK_WEBHOOK_PARAM_NAME'

    def self.load(ssm_client: Aws::SSM::Client.new)
      new(ssm_client: ssm_client).load
    end

    def initialize(ssm_client:)
      @ssm_client = ssm_client
    end

    def load
      config_param_name = ENV.fetch(CONFIG_PARAM_ENV)
      slack_param_name = ENV.fetch(SLACK_WEBHOOK_PARAM_ENV)

      config_json = get_parameter(config_param_name, with_decryption: false)
      slack_webhook_url = get_parameter(slack_param_name, with_decryption: true)

      parsed = JSON.parse(config_json)

      Config.new(
        feeds: parsed['feeds'] || [],
        slack_webhook_url: slack_webhook_url
      )
    end

    private

    def get_parameter(name, with_decryption:)
      resp = @ssm_client.get_parameter(name: name, with_decryption: with_decryption)
      resp.parameter.value
    end
  end
end
