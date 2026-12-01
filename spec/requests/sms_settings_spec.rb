# frozen_string_literal: true

describe 'SMS settings' do
  let(:account) { create(:account) }
  let(:user) { create(:user, account:) }

  before do
    sign_in(user)
  end

  describe 'GET /settings/sms' do
    it 'renders the API key form' do
      get settings_sms_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Clé API Befiana')
    end
  end

  describe 'POST /settings/sms' do
    it 'stores the key encrypted for the account' do
      expect do
        post settings_sms_path, params: { encrypted_config: { api_key: 'bf_sms_test.secret' } }
      end.to change(EncryptedConfig, :count).by(1)

      expect(response).to redirect_to(settings_sms_path)
      expect(EncryptedConfig.find_by(account:, key: EncryptedConfig::SMS_CONFIGS_KEY).readable_value)
        .to eq('api_key' => 'bf_sms_test.secret')
      expect(Accounts.sms_api_key(account)).to eq('bf_sms_test.secret')
      expect(Accounts.sms_api_key_source(account)).to eq('account')
    end

    it 'accepts a Bearer-prefixed key' do
      post settings_sms_path, params: { encrypted_config: { api_key: 'Bearer bf_sms_test.secret' } }

      expect(response).to redirect_to(settings_sms_path)
      expect(Accounts.sms_api_key(account)).to eq('bf_sms_test.secret')
    end

    it 'rejects a key with an unexpected format' do
      post settings_sms_path, params: { encrypted_config: { api_key: 'not-a-key' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(EncryptedConfig.find_by(account:, key: EncryptedConfig::SMS_CONFIGS_KEY)).to be_nil
    end
  end

  describe 'DELETE /settings/sms' do
    it 'removes the stored key' do
      EncryptedConfig.create!(account:, key: EncryptedConfig::SMS_CONFIGS_KEY,
                              value: { 'api_key' => 'bf_sms_test.secret' })

      delete settings_sms_path

      expect(response).to redirect_to(settings_sms_path)
      expect(EncryptedConfig.find_by(account:, key: EncryptedConfig::SMS_CONFIGS_KEY)).to be_nil
    end
  end
end
