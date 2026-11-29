# frozen_string_literal: true

namespace :yotech do
  desc 'Repair or remove EncryptedConfig rows that can no longer be decrypted'
  task repair_encrypted_configs: :environment do
    repaired = 0
    deleted = 0

    EncryptedConfig.find_each do |config|
      next unless config.unreadable?

      replacement =
        case config.key
        when EncryptedConfig::ESIGN_CERTS_KEY
          Accounts::EnsureEsignCertificate.fresh_cert_pem_hash
        when EncryptedConfig::TIMESTAMP_SERVER_URL_KEY
          ''
        end

      if replacement.nil?
        EncryptedConfig.where(id: config.id).delete_all
        deleted += 1
        Rails.logger.info("[yotech] deleted #{config.key} (account #{config.account_id})")
      else
        config.update_columns(value: replacement)
        repaired += 1
        Rails.logger.info("[yotech] reset #{config.key} (account #{config.account_id})")
      end
    end

    Rails.logger.info("[yotech] encrypted config repair done: #{repaired} reset, #{deleted} deleted")
  end
end
