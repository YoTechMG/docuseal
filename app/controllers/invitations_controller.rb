# frozen_string_literal: true

class InvitationsController < Devise::PasswordsController
  before_action :redirect_to_casdoor, if: -> { Casdoor.enabled? }

  def update
    super do |resource|
      resource.confirmed_at ||= Time.current if resource.errors.empty?

      PasswordsController::Current.user = resource
    end
  end

  private

  def redirect_to_casdoor
    redirect_to new_user_session_path, alert: I18n.t('casdoor_password_reset_disabled')
  end
end
