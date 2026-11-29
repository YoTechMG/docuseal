# frozen_string_literal: true

class ApiSettingsController < ApplicationController
  before_action :ensure_readable_access_token, only: :index

  def index
    authorize!(:read, current_user.access_token)
    @api_token = current_user.access_token.readable_token
    @integration = Yotech::IntegrationApi.account_token_for(current_account)
  end

  def create
    if params[:kind] == 'integration'
      authorize!(:manage, EncryptedConfig.new(account: current_account, key: Yotech::IntegrationApi::ACCOUNT_TOKEN_KEY))
      Yotech::IntegrationApi.rotate_account_token!(current_account)
      return redirect_back(fallback_location: settings_api_index_path, notice: 'Jeton d’intégration du compte mis à jour.')
    end

    authorize!(:manage, current_user.access_token)

    current_user.access_token.rotate_token!

    redirect_back(fallback_location: settings_api_index_path, notice: I18n.t('api_token_has_been_updated'))
  end

  private

  def ensure_readable_access_token
    token = current_user.access_token
    return if token.readable_token.present?

    token.rotate_token!
  rescue StandardError => e
    Rails.logger.warn("[api] access token reset failed: #{e.class}: #{e.message}")
    token.destroy! if token.persisted?
    current_user.reload
    current_user.access_token
  end
end