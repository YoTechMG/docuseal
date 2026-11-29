# frozen_string_literal: true

class SmsSettingsController < ApplicationController
  before_action :load_encrypted_config
  authorize_resource :encrypted_config, only: :index
  authorize_resource :encrypted_config, parent: false, except: :index

  def index; end

  def create
    merged = (@encrypted_config.value || {}).merge(sms_config_params)
    merged['provider'] = 'befiana'

    if @encrypted_config.update(value: merged)
      redirect_to settings_sms_index_path, notice: I18n.t('changes_have_been_saved')
    else
      render :index, status: :unprocessable_content
    end
  rescue StandardError => e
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
  end

  def sms_config_params
    params.require(:encrypted_config).require(:value).permit(:api_key).to_h.compact_blank
  end
end