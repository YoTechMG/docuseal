# frozen_string_literal: true

module SendSms
  module_function

  BEFIANA_MESSAGES_URL = 'https://api.befiana.cloud/api/sms/v2/messages/'

  # L'API Befiana v2 n'expose que la collection /api/sms/v2/messages/ sur son
  # hôte officiel. Une URL avec un autre chemin, un slash manquant ou un slash
  # doublé répond 404 not_found et aucun SMS n'est envoyé. On force donc l'URL
  # canonique dès qu'il s'agit de l'hôte api.befiana.cloud ; les proxies ou
  # sandboxes sur un autre hôte restent inchangés.
  def normalize_endpoint(value)
    url = value.to_s.strip
    return BEFIANA_MESSAGES_URL if url.empty?
    return BEFIANA_MESSAGES_URL if url.include?('api.befiana.cloud')

    url
  end

  BEFIANA_URL = normalize_endpoint(ENV.fetch('BEFIANA_SMS_URL', BEFIANA_MESSAGES_URL))
  MAX_MESSAGE_BYTES = 120
  V2_MAX_TEXT_BYTES = 320
  MADAGASCAR_COUNTRY_CODE = '261'

  Error = Class.new(StandardError)

  def call(phone:, message:, api_key:, idempotency_key: nil)
    key = api_key.to_s.strip
    raise Error, 'SMS API key is not configured' if key.blank?

    normalized = normalize_phone(phone)
    raise Error, 'Phone number is blank' if normalized.blank?

    body = truncate_message(message.to_s)
    response = post_message(normalized, body, key, idempotency_key:)

    return build_result(response) if response.success?

    raise Error, "Befiana SMS failed (#{response.status}): #{error_message(response)}"
  end

  def v2_api?
    BEFIANA_URL.include?('/sms/v2')
  end

  def post_message(phone, text, api_key, idempotency_key: nil)
    Faraday.post(BEFIANA_URL) do |req|
      req.headers['Content-Type'] = 'application/json'
      if v2_api?
        req.headers['Authorization'] = bearer(api_key)
        req.headers['Idempotency-Key'] = idempotency_key.presence || SecureRandom.uuid
        req.body = { to: phone, text: }.to_json
      else
        req.headers['Authorization'] = api_key
        req.body = { phone_number: phone, message: text }.to_json
      end
    end
  end

  def bearer(api_key)
    api_key.start_with?('Bearer ', 'bearer ') ? api_key : "Bearer #{api_key}"
  end

  # Accepts international (+261…, 00261…, 261…) and local Malagasy (0XXXXXXXXX)
  # numbers and returns the E.164 form required by the Befiana v2 API.
  def normalize_phone(phone)
    digits = phone.to_s.gsub(/[^\d+]/, '')

    return nil if digits.blank?

    return "+#{digits.delete_prefix('+')}" if digits.start_with?('+')

    digits = digits.delete_prefix('00') if digits.start_with?('00')

    return "+#{digits}" if digits.start_with?(MADAGASCAR_COUNTRY_CODE) && digits.length >= 11

    if digits.length == 10 && digits.start_with?('0')
      "+#{MADAGASCAR_COUNTRY_CODE}#{digits[1..]}"
    elsif digits.length == 9
      "+#{MADAGASCAR_COUNTRY_CODE}#{digits}"
    else
      "+#{digits}"
    end
  end

  def truncate_message(message)
    limit = v2_api? ? V2_MAX_TEXT_BYTES : MAX_MESSAGE_BYTES
    return message if message.bytesize <= limit

    message.byteslice(0, limit).scrub
  end

  def build_result(response)
    data = parse_body(response.body)

    { status: response.status, body: response.body, data: }
  end

  def error_message(response)
    data = parse_body(response.body)
    error = data['error'] if data.is_a?(Hash)

    return response.body.to_s.truncate(200) unless error.is_a?(Hash)

    [
      error['code'],
      error['message'],
      error['details'].is_a?(Hash) ? error['details'].to_json : nil
    ].compact_blank.join(' — ').truncate(300)
  end

  def parse_body(body)
    return {} if body.blank?

    JSON.parse(body)
  rescue JSON::ParserError
    { 'raw' => body.to_s.truncate(300) }
  end
end
