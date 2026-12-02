# frozen_string_literal: true

RSpec.describe SendSms do
  let(:api_key) { 'bf_sms_test.secret' }
  let(:phone) { '+261376872782' }
  let(:message) { 'Bonjour, signez votre document.' }

  describe '.normalize_endpoint' do
    it 'forces the canonical messages collection for the official Befiana host' do
      expect(described_class.normalize_endpoint('https://api.befiana.cloud/api/sms/v2/messages'))
        .to eq('https://api.befiana.cloud/api/sms/v2/messages/')
      expect(described_class.normalize_endpoint('https://api.befiana.cloud/api/sms/v2/'))
        .to eq('https://api.befiana.cloud/api/sms/v2/messages/')
      expect(described_class.normalize_endpoint('https://api.befiana.cloud/api/sms/v2/messages/'))
        .to eq('https://api.befiana.cloud/api/sms/v2/messages/')
      expect(described_class.normalize_endpoint('')).to eq('https://api.befiana.cloud/api/sms/v2/messages/')
    end

    it 'keeps custom proxy or sandbox URLs unchanged' do
      expect(described_class.normalize_endpoint('https://proxy.example/send'))
        .to eq('https://proxy.example/send')
    end
  end

  describe '.normalize_phone' do
    it 'keeps international numbers' do
      expect(described_class.normalize_phone('+261 37 687 2782')).to eq('+261376872782')
      expect(described_class.normalize_phone('00261376872782')).to eq('+261376872782')
      expect(described_class.normalize_phone('261376872782')).to eq('+261376872782')
    end

    it 'converts local Madagascar numbers' do
      expect(described_class.normalize_phone('0376872782')).to eq('+261376872782')
      expect(described_class.normalize_phone('376872782')).to eq('+261376872782')
    end

    it 'returns nil for a blank number' do
      expect(described_class.normalize_phone('')).to be_nil
      expect(described_class.normalize_phone('  ')).to be_nil
    end
  end

  describe '.call' do
    it 'sends a v2 message and returns the parsed response' do
      stub_request(:post, described_class::BEFIANA_URL)
        .with(headers: {
                'Authorization' => "Bearer #{api_key}",
                'Idempotency-Key' => 'test-key'
              },
              body: { to: phone, text: message }.to_json)
        .to_return(status: 201, headers: { 'Content-Type' => 'application/json' },
                   body: {
                     id: 'abc-123', to: phone, status: 'accepted', segments: 1, sender_name: 'BEFIANA'
                   }.to_json)

      result = described_class.call(phone:, message:, api_key:, idempotency_key: 'test-key')

      expect(result[:status]).to eq(201)
      expect(result[:data]).to include('id' => 'abc-123', 'status' => 'accepted', 'segments' => 1)
    end

    it 'normalizes the destination number before sending' do
      stub_request(:post, described_class::BEFIANA_URL)
        .with(body: { to: phone, text: message }.to_json)
        .to_return(status: 201, headers: { 'Content-Type' => 'application/json' }, body: { id: 'abc' }.to_json)

      described_class.call(phone: '0376872782', message:, api_key:)

      expect(WebMock).to have_requested(:post, described_class::BEFIANA_URL)
        .with(body: { to: phone, text: message }.to_json)
    end

    it 'raises with the provider error code' do
      stub_request(:post, described_class::BEFIANA_URL)
        .to_return(status: 400, headers: { 'Content-Type' => 'application/json' },
                   body: {
                     error: {
                       code: 'validation_error',
                       message: 'The request is invalid.',
                       details: { to: ['Invalid number'] }
                     }
                   }.to_json)

      expect { described_class.call(phone:, message:, api_key:) }
        .to raise_error(SendSms::Error, /validation_error.*The request is invalid/m)
    end

    it 'raises when the API key is missing' do
      expect { described_class.call(phone:, message:, api_key: '') }
        .to raise_error(SendSms::Error, /API key is not configured/)
    end
  end
end
