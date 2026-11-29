# frozen_string_literal: true

module Accounts
  module EnsureEsignCertificate
    module_function

    def call(account)
      return if Docuseal::CERTS.present?

      config = EncryptedConfig.find_or_initialize_by(account:, key: EncryptedConfig::ESIGN_CERTS_KEY)
      return config if usable?(config.readable_value)

      pem_hash = fresh_cert_pem_hash

      if config.persisted?
        # Also covers rows whose ciphertext cannot be decrypted.
        config.update_columns(value: pem_hash)
      else
        config.value = pem_hash
        config.save!
      end
      config
    end

    def fresh_cert_pem_hash
      GenerateCertificate.call(Docuseal.product_name).transform_values(&:to_pem)
    end

    def usable?(value)
      return false unless value.is_a?(Hash) && value['cert'].present?

      GenerateCertificate.load_pkcs(value)

      true
    rescue OpenSSL::OpenSSLError, TypeError, ArgumentError
      false
    end
  end
end