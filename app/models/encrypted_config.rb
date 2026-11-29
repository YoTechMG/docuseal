# frozen_string_literal: true

# == Schema Information
#
# Table name: encrypted_configs
#
#  id         :bigint           not null, primary key
#  key        :string           not null
#  value      :text             not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_encrypted_configs_on_account_id          (account_id)
#  index_encrypted_configs_on_account_id_and_key  (account_id,key) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#
class EncryptedConfig < ApplicationRecord
  CONFIG_KEYS = [
    FILES_STORAGE_KEY = 'active_storage',
    EMAIL_SMTP_KEY = 'action_mailer_smtp',
    ESIGN_CERTS_KEY = 'esign_certs',
    SMS_CONFIGS_KEY = 'sms_configs',
    TIMESTAMP_SERVER_URL_KEY = 'timestamp_server_url',
    APP_URL_KEY = 'app_url'
  ].freeze

  belongs_to :account

  encrypts :value

  serialize :value, coder: JSON

  # Decryption can fail after key rotation, DB copy, or corrupted rows — never crash the request.
  def readable_value
    value
  rescue ActiveRecord::Encryption::Errors::Decryption,
         ActiveRecord::Encryption::Errors::Encoding,
         JSON::ParserError,
         TypeError
    nil
  end

  def ciphertext_present?
    read_attribute_before_type_cast(:value).present?
  end

  def unreadable?
    persisted? && ciphertext_present? && readable_value.nil?
  end

  # save!/update! cannot be used here: dirty tracking deserializes the original
  # (undecryptable) value and raises before the UPDATE is issued. update_columns
  # writes the new ciphertext directly, bypassing that read.
  def repair_unreadable_value!(replacement = {})
    return self unless unreadable?

    update_columns(value: replacement)
    self
  end
end
