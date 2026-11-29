# frozen_string_literal: true

class SmsSettingsController < ApplicationController
  before_action do
    authorize!(:manage, :sms_verification)
  end

  def index
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
  end
end