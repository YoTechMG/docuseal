# frozen_string_literal: true

# Casdoor OAuth 2.0 client used by the YoTech DocuSeal instance.
#
# The flow mirrors the one used by the YoTech ERP:
#   1. Redirect the browser to /login/oauth/authorize with org/app hints.
#   2. Exchange the authorization code on /api/login/oauth/access_token.
#   3. Read the signed-in account on /api/get-account (fallback: /api/userinfo).
#
# The integration is enabled as soon as CASDOOR_URL is present (or when
# CASDOOR_ENABLED=true). When disabled, DocuSeal keeps its original password
# authentication so the app remains usable in development and tests.
module Casdoor
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class AuthenticationError < Error; end

  REQUIRED_ENV_VARS = %w[CASDOOR_URL CASDOOR_CLIENT_ID CASDOOR_CLIENT_SECRET].freeze
  ADMIN_ROLE_ALIASES = %w[admin built-in].freeze
  HTTP_TIMEOUT = 10

  module_function

  def enabled?
    ENV['CASDOOR_ENABLED'].to_s == 'true' || ENV['CASDOOR_URL'].to_s.strip.present?
  end

  def ensure_configured!
    missing = REQUIRED_ENV_VARS.reject { |key| ENV[key].to_s.strip.present? }
    return if missing.empty?

    raise ConfigurationError, "Casdoor configuration is incomplete: #{missing.join(', ')}"
  end

  def url
    ENV['CASDOOR_URL'].to_s.strip.chomp('/')
  end

  def client_id
    ENV['CASDOOR_CLIENT_ID'].to_s
  end

  def client_secret
    ENV['CASDOOR_CLIENT_SECRET'].to_s
  end

  def organization
    ENV['CASDOOR_ORGANIZATION'].presence || 'yotech'
  end

  def application
    ENV['CASDOOR_APP_NAME'].presence || 'yotech'
  end

  def auto_provision?
    ENV.fetch('CASDOOR_AUTO_PROVISION_USERS', 'true').to_s.downcase != 'false'
  end

  def redirect_uri
    ENV['CASDOOR_REDIRECT_URI'].presence || default_redirect_uri
  end

  def default_redirect_uri
    options = Docuseal.default_url_options
    protocol = options[:protocol].presence || 'http'
    host = options[:host].presence || 'localhost'
    port = options[:port].to_i
    host = "#{host}:#{port}" if port.positive? && port != default_port(protocol)

    "#{protocol}://#{host}/casdoor/callback"
  end

  def default_port(protocol)
    protocol == 'https' ? 443 : 80
  end

  def authorize_url(state:)
    ensure_configured!
    query = {
      client_id: client_id,
      response_type: 'code',
      redirect_uri: redirect_uri,
      scope: 'openid profile email',
      state: state,
      org: organization,
      app: application
    }

    "#{url}/login/oauth/authorize?#{query.to_query}"
  end

  def exchange_code(code)
    ensure_configured!
    response = Faraday.post("#{url}/api/login/oauth/access_token") do |request|
      request.headers['Content-Type'] = 'application/json'
      request.headers['Accept'] = 'application/json'
      request.options.timeout = HTTP_TIMEOUT
      request.body = {
        grant_type: 'authorization_code',
        client_id: client_id,
        client_secret: client_secret,
        code: code,
        redirect_uri: redirect_uri
      }.to_json
    end

    data = parse_json(response)

    if !response.success? || data['error'].present? || data['status'] == 'error'
      raise AuthenticationError,
            data['msg'] || data['error_description'] || data['error'] || 'Casdoor token exchange failed'
    end

    raise AuthenticationError, 'Casdoor did not return an access token' if data['access_token'].blank?

    data
  rescue Faraday::Error => e
    raise AuthenticationError, "Casdoor connection failed: #{e.message}"
  end

  def account_for(access_token)
    ensure_configured!
    response = casdoor_get('/api/get-account', access_token)
    account = unwrap_user(parse_json(response))
    return account if response.success? && usable_account?(account)

    response = casdoor_get('/api/userinfo', access_token)
    data = parse_json(response)
    account = unwrap_user(data)

    unless response.success?
      raise AuthenticationError,
            data['msg'] || data['error_description'] || data['error'] || 'Unable to fetch Casdoor profile'
    end

    raise AuthenticationError, 'Casdoor profile is incomplete' unless usable_account?(account)

    account
  rescue Faraday::Error => e
    raise AuthenticationError, "Casdoor connection failed: #{e.message}"
  end

  def casdoor_get(path, access_token)
    Faraday.get("#{url}#{path}") do |request|
      request.headers['Authorization'] = "Bearer #{access_token}"
      request.headers['Accept'] = 'application/json'
      request.options.timeout = HTTP_TIMEOUT
    end
  end

  def unwrap_user(payload)
    return {} unless payload.is_a?(Hash)

    data = payload['data']
    candidates = []
    candidates << data['user'] if data.is_a?(Hash) && data['user'].is_a?(Hash)
    candidates << payload['user'] if payload['user'].is_a?(Hash)
    candidates << data if data.is_a?(Hash)
    candidates << payload

    candidates.find { |candidate| usable_account?(candidate) } || data || payload
  end

  def usable_account?(account)
    return false unless account.is_a?(Hash)

    %w[id sub name email mail displayName preferred_username].any? { |key| account[key].to_s.present? }
  end

  def roles_for(account, access_token)
    names = []
    extract_role_names(names, account['roles']) if account.is_a?(Hash)
    extract_role_names(names, account['role']) if account.is_a?(Hash)
    token_payload = decode_token(access_token)
    extract_role_names(names, token_payload['roles'])
    extract_role_names(names, token_payload['role'])

    names.uniq
  end

  def extract_role_names(names, value)
    roles = value.is_a?(Array) ? value : [value]

    roles.each do |role|
      case role
      when String
        names << role
      when Hash
        name = role['name'].to_s
        owner = role['owner'].to_s
        next if name.blank?

        names << (name.include?('/') || owner.blank? ? name : "#{owner}/#{name}")
      end
    end
  end

  def decode_token(token)
    return {} if token.blank?

    JWT.decode(token, nil, false).first || {}
  rescue JWT::DecodeError
    {}
  end

  def normalize_role_name(value)
    value.to_s.split('/').last.to_s.downcase.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').strip
  end

  def admin?(roles)
    Array(roles).map { |role| normalize_role_name(role) }.any? { |role| ADMIN_ROLE_ALIASES.include?(role) }
  end

  def parse_json(response)
    body = response.respond_to?(:body) ? response.body : response
    return {} if body.blank?

    JSON.parse(body)
  rescue JSON::ParserError
    {}
  end
end
