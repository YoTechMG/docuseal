# frozen_string_literal: true

module SendSms
  BEFIANA_URL = ENV.fetch('BEFIANA_SMS_URL', 'https://api.befiana.cloud/api/smsko/v1/send/')
  MAX_MESSAGE_BYTES = 120

  Error = Class.new(StandardError)

  module_function

  def call(phone:, message:, api_key:)
    key = api_key.to_s.strip
    raise Error, 'SMS API key is not configured' if key.blank?

    normalized = normalize_phone(phone)
    body = truncate_message(message.to_s)

    response = Faraday.post(BEFIANA_URL) do |req|
      req.headers['Authorization'] = key
      req.headers['Content-Type'] = 'application/json'
      req.body = { phone_number: normalized, message: body }.to_json
    end

    return { status: response.status, body: response.body } if response.success?

    raise Error, "Befiana SMS failed (#{response.status}): #{response.body.to_s.truncate(200)}"
  end

  def normalize_phone(phone)
    digits = phone.to_s.gsub(/[^\d+]/, '')
    return digits if digits.start_with?('+')

    digits = digits.sub(/\A0+/, '')
    "+#{digits}"
  end

  def truncate_message(message)
    return message if message.bytesize <= MAX_MESSAGE_BYTES

    message.byteslice(0, MAX_MESSAGE_BYTES).scrub
  end
end