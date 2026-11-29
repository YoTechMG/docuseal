# frozen_string_literal: true

module SendSms
  BEFIANA_URL = ENV.fetch('BEFIANA_SMS_URL', 'https://api.befiana.cloud/api/sms/v2/messages/')
  MAX_MESSAGE_BYTES = 120
  V2_MAX_TEXT_BYTES = 320

  Error = Class.new(StandardError)

  module_function

  def call(phone:, message:, api_key:)
    key = api_key.to_s.strip
    raise Error, 'SMS API key is not configured' if key.blank?

    normalized = normalize_phone(phone)
    body = truncate_message(message.to_s)
    response = post_message(normalized, body, key)

    return { status: response.status, body: response.body } if response.success?

    raise Error, "Befiana SMS failed (#{response.status}): #{response.body.to_s.truncate(200)}"
  end

  def v2_api?
    BEFIANA_URL.include?('/sms/v2')
  end

  def post_message(phone, text, api_key)
    Faraday.post(BEFIANA_URL) do |req|
      req.headers['Content-Type'] = 'application/json'
      if v2_api?
        req.headers['Authorization'] = bearer(api_key)
        req.headers['Idempotency-Key'] = SecureRandom.uuid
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

  def normalize_phone(phone)
    digits = phone.to_s.gsub(/[^\d+]/, '')
    return digits if digits.start_with?('+')

    digits = digits.sub(/\A0+/, '')
    "+#{digits}"
  end

  def truncate_message(message)
    limit = v2_api? ? V2_MAX_TEXT_BYTES : MAX_MESSAGE_BYTES
    return message if message.bytesize <= limit

    message.byteslice(0, limit).scrub
  end
end