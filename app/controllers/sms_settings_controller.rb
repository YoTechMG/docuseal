# frozen_string_literal: true

class SmsSettingsController < ApplicationController
  API_KEY_FORMAT = /\Abf_sms_[A-Za-z0-9._-]+\z/

  before_action do
    authorize!(:manage, :sms_verification)
  end

  def show
    @encrypted_config = load_encrypted_config
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
  end

  def create
    @encrypted_config = load_encrypted_config
    api_key = normalize_api_key(params.dig(:encrypted_config, :api_key))

    return redirect_to settings_sms_path, alert: 'Saisissez une clé API Befiana.' if api_key.blank?

    unless api_key.match?(API_KEY_FORMAT)
      @befiana_status = Yotech::BefianaSms.status_for(current_account)
      flash.now[:alert] = 'Clé API invalide : elle doit commencer par bf_sms_.'

      return render :show, status: :unprocessable_content
    end

    repair_unreadable_config!

    value = @encrypted_config.readable_value
    value = {} unless value.is_a?(Hash)

    @encrypted_config.update!(value: value.merge('api_key' => api_key))

    redirect_to settings_sms_path, notice: 'Clé API Befiana enregistrée.'
  rescue ActiveRecord::RecordInvalid => e
    @befiana_status = Yotech::BefianaSms.status_for(current_account)
    flash.now[:alert] = e.record.errors.full_messages.to_sentence

    render :show, status: :unprocessable_content
  end

  def destroy
    EncryptedConfig.find_by(account: current_account, key: EncryptedConfig::SMS_CONFIGS_KEY)&.destroy!

    redirect_to settings_sms_path, notice: 'Clé API enregistrée supprimée.'
  end

  private

  def load_encrypted_config
    EncryptedConfig.find_or_initialize_by(account: current_account, key: EncryptedConfig::SMS_CONFIGS_KEY)
  end

  def normalize_api_key(value)
    value.to_s.strip.sub(/\ABearer\s+/i, '').strip
  end

  def repair_unreadable_config!
    return unless @encrypted_config.unreadable?

    @encrypted_config.repair_unreadable_value!({})
    @encrypted_config.reload
  end
end
