# frozen_string_literal: true

class CasdoorSessionsController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :maybe_redirect_to_setup
  skip_authorization_check

  before_action :redirect_if_signed_in, only: :new
  before_action :ensure_casdoor_enabled

  def new
    state = SecureRandom.hex(32)

    session[:casdoor_state] = state
    session[:casdoor_redir] = params[:redir] if params[:redir].present?

    redirect_to Casdoor.authorize_url(state:), allow_other_host: true
  rescue Casdoor::ConfigurationError => e
    Rails.logger.error("Casdoor configuration error: #{e.message}")

    redirect_to new_user_session_path, alert: I18n.t('casdoor_configuration_missing')
  end

  def create
    state = session.delete(:casdoor_state)

    if params[:error].present?
      Rails.logger.warn("Casdoor authorization error: #{params[:error]} #{params[:error_description]}")

      redirect_to new_user_session_path, alert: I18n.t('casdoor_authentication_failed')
      return
    end

    unless valid_state?(state, params[:state])
      redirect_to new_user_session_path, alert: I18n.t('casdoor_invalid_state')
      return
    end

    user = authenticate_with_casdoor(params[:code])

    if user
      sign_in(user)
      redirect_to after_casdoor_sign_in_path
    else
      redirect_to new_user_session_path, alert: I18n.t('casdoor_user_not_provisioned')
    end
  rescue Casdoor::ConfigurationError => e
    Rails.logger.error("Casdoor configuration error: #{e.message}")

    redirect_to new_user_session_path, alert: I18n.t('casdoor_configuration_missing')
  rescue Casdoor::Error, CasdoorUserSync::Unauthorized => e
    Rails.logger.warn("Casdoor authentication failed: #{e.message}")

    redirect_to new_user_session_path, alert: I18n.t('casdoor_authentication_failed')
  end

  private

  def authenticate_with_casdoor(code)
    raise Casdoor::AuthenticationError, 'Missing Casdoor authorization code' if code.blank?

    token = Casdoor.exchange_code(code)
    account = Casdoor.account_for(token['access_token'])

    CasdoorUserSync.call(account:, access_token: token['access_token'])
  end

  def valid_state?(expected, given)
    given = given.to_s

    return false if expected.blank? || given.blank?
    return false unless expected.bytesize == given.bytesize

    ActiveSupport::SecurityUtils.secure_compare(expected, given)
  end

  def redirect_if_signed_in
    redirect_to root_path if signed_in?
  end

  def ensure_casdoor_enabled
    redirect_to new_user_session_path, alert: I18n.t('casdoor_configuration_missing') unless Casdoor.enabled?
  end

  def after_casdoor_sign_in_path
    redir = session.delete(:casdoor_redir)
    return console_redirect_index_path(redir:) if redir.present? && redir.start_with?(Docuseal::CONSOLE_URL)
    return redir if redir.present? && redir.start_with?('/') && !redir.start_with?('//')

    root_path
  end
end
