# frozen_string_literal: true

Rails.configuration.to_prepare do
  ActiveRecord::Tasks::DatabaseTasks.migrate if ENV['RAILS_ENV'] == 'production' && ENV['RUN_MIGRATIONS'] != 'false'

  next unless defined?(Template) && Template.table_exists?

  Template.where(source: 'api').where.not(archived_at: nil).update_all(archived_at: nil)
rescue StandardError => e
  Rails.logger.warn("[yotech] ERP templates were not restored: #{e.class}: #{e.message}")
end
