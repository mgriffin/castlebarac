# frozen_string_literal: true

class CreateForms < ActiveRecord::Migration[8.1]
  def change
    create_table :forms do |t|
      t.string :title, limit: 256, null: false
      t.string :slug, null: false, index: { unique: true }
      t.text :confirmation_message
      t.string :status, null: false, default: "draft"
      t.datetime :closes_at
      t.datetime :closed_at
      t.boolean :sign_in_required, null: false, default: false
      t.integer :age_year, null: false
      t.integer :min_age
      t.integer :max_age
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :form_questions do |t|
      t.references :form, null: false, foreign_key: true
      t.integer :position, null: false, default: 0
      t.string :kind, null: false
      t.string :label, limit: 512, null: false
      t.text :help_text
      t.boolean :required, null: false, default: false
      # Points at form_options, which doesn't exist yet
      t.integer :shown_if_option_id, index: true
      t.timestamps
    end

    create_table :form_options do |t|
      t.references :form_question, null: false, foreign_key: true
      t.integer :position, null: false, default: 0
      t.string :label, limit: 256, null: false
      t.integer :min_age
      t.integer :max_age
      t.timestamps
    end
    add_foreign_key :form_questions, :form_options, column: :shown_if_option_id
  end
end
