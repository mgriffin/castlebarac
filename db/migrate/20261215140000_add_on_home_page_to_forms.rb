# frozen_string_literal: true

class AddOnHomePageToForms < ActiveRecord::Migration[8.1]
  def change
    add_column :forms, :on_home_page, :boolean, null: false, default: false
  end
end
