# frozen_string_literal: true

module Yotech
  module BefianaSms
    Status = Data.define(:ready, :api_key_masked, :endpoint_url, :source)

    module_function

    def status_for(account = nil)
      key = Accounts.sms_api_key(account)

      Status.new(
        ready: key.present?,
        api_key_masked: mask_key(key),
        endpoint_url: SendSms::BEFIANA_URL,
        source: Accounts.sms_api_key_source(account)
      )
    end

    def mask_key(key)
      return nil if key.blank?

      return '••••••••' if key.length < 8

      "#{key.first(4)}••••#{key.last(4)}"
    end
  end
end
