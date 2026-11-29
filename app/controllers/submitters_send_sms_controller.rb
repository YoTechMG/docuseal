# frozen_string_literal: true

class SubmittersSendSmsController < ApplicationController
  load_and_authorize_resource :submitter

  def create
    authorize!(:update, @submitter)

    unless Accounts.can_send_sms?(@submitter.account)
      return redirect_back(fallback_location: submission_path(@submitter.submission), alert: I18n.t('sms_not_configured'))
    end

    if SubmissionEvent.exists?(submitter: @submitter,
                               event_type: 'send_sms',
                               created_at: 10.hours.ago..Time.current)
      return redirect_back(fallback_location: submission_path(@submitter.submission), alert: I18n.t('sms_has_been_sent'))
    end

    unless Submitters::EnqueueInvitationSms.call(@submitter.id)
      return redirect_back(fallback_location: submission_path(@submitter.submission),
                           alert: I18n.t('sms_not_configured'))
    end

    @submitter.sent_at ||= Time.current
    @submitter.save!

    redirect_back(fallback_location: submission_path(@submitter.submission), notice: I18n.t('sms_has_been_sent'))
  end
end