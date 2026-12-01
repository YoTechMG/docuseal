# frozen_string_literal: true

module Submitters
  module EnqueueInvitationSms
    module_function

    def call(submitter_id, perform_in: nil, idempotency_key: nil)
      # Generated once per enqueue so Sidekiq retries replay the same Befiana
      # request instead of sending a duplicate SMS.
      args = { 'submitter_id' => submitter_id, 'idempotency_key' => idempotency_key.presence || SecureRandom.uuid }

      if perform_in
        SendSubmitterInvitationSmsJob.perform_in(perform_in, args)
      else
        SendSubmitterInvitationSmsJob.perform_async(args)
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
