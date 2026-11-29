# frozen_string_literal: true

module Yotech
  module BefianaSms
    Status = Data.define(:ready, :api_key_masked, :endpoint_url)

    module_function

    def status_for(_account = nil)
      key = ENV['BEFIANA_SMS_API_KEY'].presence || ENV['SMS_API_KEY'].presence

      Status.new(
        ready: key.present?,
        api_key_masked: mask_key(key),
        endpoint_url: SendSms::BEFIANA_URL
      )
    end

    def mask_key(key)
      return nil if key.blank?

      return '••••••••' if key.length < 8

      "#{key.first(4)}••••#{key.last(4)}"
    end
  end
end