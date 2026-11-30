# frozen_string_literal: true

module Docuseal
  PRODUCT_URL = ENV.fetch('APP_URL', 'http://localhost:3000')
  PRODUCT_EMAIL_URL = PRODUCT_URL
  NEWSLETTER_URL = PRODUCT_URL
  PRODUCT_NAME = 'YoTech'
  LOGO_PATH = '/images/yotech-logo.png'
  DEFAULT_APP_URL = ENV.fetch('APP_URL', 'http://localhost:3000')
  GITHUB_URL = nil
  DISCORD_URL = nil
  TWITTER_URL = nil
  TWITTER_HANDLE = nil
  CHATGPT_URL = nil
  APP_STORE_URL = nil
  GOOGLE_PLAY_URL = nil
  SUPPORT_EMAIL = nil
  HOST = ENV.fetch('HOST', 'localhost')
  AATL_CERT_NAME = 'docuseal_aatl'
  CONSOLE_URL = if Rails.env.development?
                  'http://console.localhost.io:3001'
                elsif ENV['MULTITENANT'] == 'true'
                  "https://console.#{HOST}"
                else
                  PRODUCT_URL
                end
  CLOUD_URL = PRODUCT_URL
  CDN_URL = if Rails.env.development?
              'http://localhost:3000'
            elsif ENV['MULTITENANT'] == 'true'
              "https://cdn.#{HOST}"
            else
              PRODUCT_URL
            end

  CERTS = JSON.parse(ENV.fetch('CERTS', '{}'))
  TIMESERVER_URL = ENV.fetch('TIMESERVER_URL', nil)
  VERSION_FILE_PATH = Rails.root.join('.version')
  VERSION_FILE2_PATH = Rails.public_path.join('version')

  DEFAULT_URL_OPTIONS = {
    host: HOST,
    protocol: ENV['FORCE_SSL'].present? ? 'https' : 'http'
  }.freeze

  # YoTech self-hosted: former DocuSeal Pro / Console license gates are always on.
  # `event_log_download` is intentionally left out: it is backed by Pro-only code.
  # The open-source views render `submissions/_download_event_log`, which is not
  # shipped here, so granting the ability makes any submission with a completed
  # signer fail with a 500 (Missing partial submissions/_download_event_log).
  PREMIUM_ABILITIES = %i[
    countless bulk_send sms_verification personalization_advanced email_reminders saml_sso
    tenants tenants_test download_users custom_logo reply_to cfr disable_decline delegate_form
    resend_all mcp
  ].freeze

  module_function

  def version
    @version ||=
      if VERSION_FILE_PATH.exist?
        VERSION_FILE_PATH.read.strip
      elsif VERSION_FILE2_PATH.exist?
        VERSION_FILE2_PATH.each_line.first.to_s.strip
      end
  end

  def multitenant?
    ENV['MULTITENANT'] == 'true'
  end

  def advanced_formats?
    multitenant?
  end

  def demo?
    ENV['DEMO'] == 'true'
  end

  def active_storage_public?
    ENV['ACTIVE_STORAGE_PUBLIC'] == 'true'
  end

  def default_pkcs
    return if Docuseal::CERTS['enabled'] == false

    @default_pkcs ||= GenerateCertificate.load_pkcs(Docuseal::CERTS)
  end

  def fulltext_search?
    return @fulltext_search unless @fulltext_search.nil?

    @fulltext_search =
      if SearchEntry.table_exists?
        Docuseal.multitenant? || AccountConfig.exists?(key: :fulltext_search, value: true)
      else
        false
      end
  end

  def enable_pwa?
    true
  end

  def pdf_format
    @pdf_format ||= ENV['PDF_FORMAT'].to_s.downcase
  end

  def trusted_certs
    @trusted_certs ||=
      ENV['TRUSTED_CERTS'].to_s.gsub('\\n', "\n").split("\n\n").map do |base64|
        OpenSSL::X509::Certificate.new(base64)
      end
  end

  def default_url_options
    return DEFAULT_URL_OPTIONS if multitenant?

    @default_url_options ||= begin
      value = EncryptedConfig.find_by(key: EncryptedConfig::APP_URL_KEY)&.value if ENV['APP_URL'].blank?
      value ||= DEFAULT_APP_URL
      url = Addressable::URI.parse(value)
      { host: url.host, port: url.port, protocol: url.scheme }
    end
  end

  def product_name
    PRODUCT_NAME
  end

  def refresh_default_url_options!
    @default_url_options = nil
  end

  def premium?
    true
  end
end
