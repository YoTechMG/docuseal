# frozen_string_literal: true

class SendSubmitterInvitationSmsJob
  include Sidekiq::Job

  def perform(params = {})
    submitter = Submitter.find(params['submitter_id'])

    return if submitter.completed_at?
    return if submitter.declined_at?
    return if submitter.submission.archived_at?
    return if submitter.submission.expired?
    return if submitter.template&.archived_at?
    return if submitter.phone.blank?
    return unless Accounts.can_send_sms?(submitter.account)

    locale = submitter.account.locale
    result = I18n.with_locale(locale) do
      template_key =
        if submitter.viewer?
          :submitter_invitation_sms_body_view
        else
          :submitter_invitation_sms_body_sign
        end

      message = ReplaceEmailVariables.call(I18n.t(template_key), submitter:, tracking_event_type: 'click_sms')
      api_key = Accounts.sms_api_key(submitter.account)

      SendSms.call(phone: submitter.phone, message:, api_key:, idempotency_key: params['idempotency_key'])
    end

    sms = result[:data].is_a?(Hash) ? result[:data] : {}

    SubmissionEvent.create!(submitter:, event_type: 'send_sms',
                            data: {
                              provider: 'befiana',
                              message_id: sms['id'],
                              status: sms['status'],
                              segments: sms['segments'],
                              sender_name: sms['sender_name']
                            }.compact)

    submitter.sent_at ||= Time.current
    submitter.save!
  rescue SendSms::Error => e
    SubmissionEvent.create!(submitter:, event_type: 'fail_sms', data: { error: e.message, provider: 'befiana' })
    raise
  end
end
