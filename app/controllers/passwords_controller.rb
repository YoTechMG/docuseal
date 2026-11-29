# frozen_string_literal: true

class PasswordsController < Devise::PasswordsController
  # rubocop:disable-next Rails/LexicallyScopedActionFilter
  skip_before_action :require_no_authentication, only: %i[edit update]

  before_action :redirect_to_casdoor, if: -> { Casdoor.enabled? }

  around_action :with_browser_locale

  class Current < ActiveSupport::CurrentAttributes
    attribute :user
  end

  def create
    super do |resource|
      resource.errors.clear unless Docuseal.multitenant?
    end
  end

  def update
    super do |resource|
      Current.user = resource
    end
  end

  private

  def redirect_to_casdoor
    redirect_to new_user_session_path, alert: I18n.t('casdoor_password_reset_disabled')
  end

  def after_resetting_password_path_for(_)
    new_session_path(resource_name)
  end
end
