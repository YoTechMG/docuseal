# frozen_string_literal: true

module Accounts
  module EnsureEsignCertificate
    module_function

    def call(account)
      return if Docuseal::CERTS.present?

      config = EncryptedConfig.find_or_initialize_by(account:, key: EncryptedConfig::ESIGN_CERTS_KEY)
      return config if usable?(config.readable_value)

      config.value = GenerateCertificate.call(Docuseal.product_name).transform_values(&:to_pem)
      config.save!
      config
    rescue OpenSSL::OpenSSLError, TypeError, ArgumentError
      config ||= EncryptedConfig.find_or_initialize_by(account:, key: EncryptedConfig::ESIGN_CERTS_KEY)
      config.value = GenerateCertificate.call(Docuseal.product_name).transform_values(&:to_pem)
      config.save!
      config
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