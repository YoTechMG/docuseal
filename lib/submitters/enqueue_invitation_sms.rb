# frozen_string_literal: true

module Submitters
  module EnqueueInvitationSms
    module_function

    def call(submitter_id, perform_in: nil)
      if perform_in
        SendSubmitterInvitationSmsJob.perform_in(perform_in, 'submitter_id' => submitter_id)
      else
        SendSubmitterInvitationSmsJob.perform_async('submitter_id' => submitter_id)
      end
      true
    rescue NameError => e
      Rails.logger.error("[SMS] Job class missing (#{e.message}) — deploy image >= 27f0a66")
      false
    rescue Redis::BaseError, RedisClient::CannotConnectError => e
      Rails.logger.error("[SMS] Redis unavailable: #{e.class}: #{e.message}")
      false
    end
  end
end