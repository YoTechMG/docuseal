# frozen_string_literal: true

module Yotech
  module BefianaSms
    Status = Data.define(:ready, :api_key_source, :api_key_masked, :endpoint_url, :account_override)

    module_function

    def status_for(account)
      env_key = ENV['BEFIANA_SMS_API_KEY'].presence || ENV['SMS_API_KEY'].presence
      account_config = EncryptedConfig.find_by(account:, key: EncryptedConfig::SMS_CONFIGS_KEY)&.readable_value
      account_key =
        if account_config.is_a?(Hash)
          account_config['api_key'].to_s.strip.presence
        end

      source, key =
        if env_key.present?
          [:server, env_key]
        elsif account_key.present?
          [:account, account_key]
        else
          [:none, nil]
        end

      Status.new(
        ready: key.present?,
        api_key_source: source,
        api_key_masked: mask_key(key),
        endpoint_url: SendSms::BEFIANA_URL,
        account_override: account_key.present? && env_key.blank?
      )
    end

    def mask_key(key)
      return nil if key.blank?

      return '••••••••' if key.length < 8

      "#{key.first(4)}••••#{key.last(4)}"
    end
  end
end