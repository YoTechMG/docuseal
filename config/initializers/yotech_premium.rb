# frozen_string_literal: true

Rails.configuration.to_prepare do
  next unless Docuseal.premium?
  next unless defined?(ActiveRecord::Base) && ActiveRecord::Base.connection.table_exists?('accounts')

  Account.find_each { |account| Accounts.ensure_self_linked!(account) }
rescue ActiveRecord::NoDatabaseError, ActiveRecord::ConnectionNotEstablished
  nil
end