# frozen_string_literal: true

class AddCasdoorFieldsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :casdoor_user_id, :string
    add_column :users, :casdoor_username, :string
    add_column :users, :casdoor_roles, :text

    add_index :users, :casdoor_user_id, unique: true
  end
end
