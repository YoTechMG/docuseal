# frozen_string_literal: true

module Yotech
  module IntegrationApi
    ACCOUNT_TOKEN_KEY = 'integration_api_token'

    module_function

    def env_token
      ENV['INTEGRATION_API_TOKEN'].to_s.strip.presence
    end

    def user_for_token(raw)
      token = raw.to_s
      return if token.blank?

      sha = Digest::SHA256.hexdigest(token)
      EncryptedConfig.where(key: ACCOUNT_TOKEN_KEY).find_each do |config|
        payload = config.readable_value
        stored_sha = payload.is_a?(Hash) ? payload['sha256'].to_s : ''
        next if stored_sha.blank? || !digest_equal?(stored_sha, sha)

        return config.account.users.active.admins.order(:id).first ||
               config.account.users.active.order(:id).first
      end

      return unless env_token.present? && digest_equal?(env_token, token)

      User.active.admins.order(:id).first || User.active.order(:id).first
    end

    def account_token_for(account)
      payload = EncryptedConfig.find_by(account:, key: ACCOUNT_TOKEN_KEY)&.readable_value
      token = payload.is_a?(Hash) ? payload['token'].to_s.presence : nil
      { configured: token.present?, token: }
    end

    def rotate_account_token!(account)
      token = SecureRandom.base58(43)
      config = EncryptedConfig.find_or_initialize_by(account:, key: ACCOUNT_TOKEN_KEY)
      config.value = { 'token' => token, 'sha256' => Digest::SHA256.hexdigest(token) }
      config.save!
      token
    end

    def digest_equal?(left, right)
      a = Digest::SHA256.hexdigest(left.to_s)
      b = Digest::SHA256.hexdigest(right.to_s)
      ActiveSupport::SecurityUtils.secure_compare(a, b)
    end
  end
end
