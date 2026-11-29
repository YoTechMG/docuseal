# frozen_string_literal: true

# Finds (or provisions) the local DocuSeal user matching a Casdoor account.
#
# Casdoor remains the single source of truth for authentication. This class
# only keeps the local user record in sync with the Casdoor identity and
# attaches new Casdoor users to the default DocuSeal account.
class CasdoorUserSync
  class Unauthorized < StandardError; end

  def self.call(account:, access_token:)
    new(account, access_token).call
  end

  def initialize(account, access_token)
    @account = account.is_a?(Hash) ? account : {}
    @access_token = access_token
  end

  def call
    return nil unless Casdoor.enabled?

    user = find_user
    return activate_user(user) if user
    return nil unless Casdoor.auto_provision? || !User.exists?

    create_user
  rescue ActiveRecord::RecordInvalid => e
    raise Unauthorized, e.record.errors.full_messages.to_sentence
  rescue ActiveRecord::RecordNotUnique
    raise Unauthorized, 'Casdoor identity is already linked to another user'
  end

  private

  def casdoor_user_id
    @casdoor_user_id ||= (@account['id'] || @account['sub']).to_s.strip.presence
  end

  def username
    @username ||= (@account['name'] || @account['preferred_username'] || @account['username']).to_s.strip.presence
  end

  def email
    @email ||= (@account['email'] || @account['mail']).to_s.strip.downcase.presence
  end

  def roles
    @roles ||= Casdoor.roles_for(@account, @access_token)
  end

  def find_user
    user = User.find_by(casdoor_user_id:) if casdoor_user_id.present?
    user ||= User.find_by('LOWER(email) = ?', email) if email.present?
    user
  end

  def activate_user(user)
    raise Unauthorized, 'User or account is archived' if user.archived_at? || user.account.archived_at?

    user.assign_attributes(casdoor_attributes)
    user.email = email if email.present? && email_available_for?(user)
    user.save! if user.changed?
    user
  end

  def create_user
    raise Unauthorized, 'Casdoor account has no email address' if email.blank?

    Account.transaction do
      User.create!(
        casdoor_attributes.merge(
          email: email,
          account: default_account,
          role: User::ADMIN_ROLE,
          password: SecureRandom.hex(32)
        )
      )
    end
  end

  def casdoor_attributes
    first_name, last_name = split_name

    attributes = {
      casdoor_username: username,
      casdoor_roles: roles.to_json
    }
    attributes[:casdoor_user_id] = casdoor_user_id if casdoor_user_id.present?
    attributes[:first_name] = first_name if first_name.present?
    attributes[:last_name] = last_name if last_name.present?
    attributes
  end

  def split_name
    given_name = (@account['firstName'] || @account['givenName'] || @account['given_names']).to_s.strip
    family_name = (@account['lastName'] || @account['familyName'] || @account['family_name']).to_s.strip

    return [given_name, family_name] if given_name.present? || family_name.present?

    split_display_name(@account['displayName'] || @account['display_name'] || @account['name'])
  end

  def split_display_name(value)
    parts = value.to_s.split
    return ['', ''] if parts.empty?
    return [parts.first, ''] if parts.length == 1

    [parts[0..-2].join(' '), parts.last]
  end

  def email_available_for?(user)
    return false if user.email.casecmp?(email)

    User.where.not(id: user.id).where('LOWER(email) = ?', email).none?
  end

  def default_account
    configured_account || Account.order(:id).first || bootstrap_account
  end

  def configured_account
    id = ENV['CASDOOR_DEFAULT_ACCOUNT_ID'].to_s.strip
    return nil if id.blank?

    Account.find_by(id: id) || raise(Unauthorized, "Casdoor default account #{id} does not exist")
  end

  def bootstrap_account
    Account.transaction do
      Account.create!(
        name: ENV['CASDOOR_DEFAULT_ACCOUNT_NAME'].presence || Casdoor.organization.capitalize,
        timezone: 'UTC',
        locale: 'en-US'
      ).tap do |account|
        Accounts.ensure_self_linked!(account)
        create_initial_configs(account)
      end
    end
  end

  def create_initial_configs(account)
    app_url = ENV['APP_URL'].presence || Docuseal::DEFAULT_APP_URL

    account.encrypted_configs.create!(key: EncryptedConfig::APP_URL_KEY, value: app_url)

    if SearchEntry.table_exists?
      account.account_configs.create!(key: :fulltext_search, value: true)
    end

    if Docuseal::CERTS.blank?
      account.encrypted_configs.create!(key: EncryptedConfig::ESIGN_CERTS_KEY,
                                        value: GenerateCertificate.call.transform_values(&:to_pem))
    end

    Docuseal.refresh_default_url_options!
  end
end
