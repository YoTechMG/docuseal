# frozen_string_literal: true

class SmsSettingsController < ApplicationController
  before_action :load_encrypted_config
  authorize_resource :encrypted_config, only: :index
  authorize_resource :encrypted_config, parent: false, except: :index

  def index
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
  end

  def create
    @befiana_status = Yotech::BefianaSms.status_for(current_account)

    if @encrypted_config.update(sms_configs)
      redirect_to settings_sms_index_path, notice: I18n.t('changes_have_been_saved')
    else
      render :index, status: :unprocessable_content
    end
  rescue ActionController::ParameterMissing
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
    flash.now[:alert] = 'Enregistrement impossible.'

    render :index, status: :unprocessable_content
  rescue StandardError => e
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
    flash.now[:alert] = e.message

    render :index, status: :unprocessable_content
  end

  def destroy
    @encrypted_config.destroy! if @encrypted_config.persisted?

    redirect_to settings_sms_index_path, notice: I18n.t('changes_have_been_saved')
  end

  private

  def load_encrypted_config
    @encrypted_config =
      EncryptedConfig.find_or_initialize_by(account: current_account, key: EncryptedConfig::SMS_CONFIGS_KEY)
    @encrypted_config.repair_unreadable_value!('provider' => 'befiana') if @encrypted_config.unreadable?
    @sms_value = @encrypted_config.readable_value || {}
  end

  def sms_configs
    incoming = params.require(:encrypted_config).permit(value: [:api_key]).fetch(:value, {}).to_h
    merged = (@encrypted_config.readable_value || {}).deep_stringify_keys.dup

    if incoming['api_key'].present?
      merged.merge!(incoming.compact_blank)
    end
    merged['provider'] = 'befiana'

    { value: merged }
  end
end