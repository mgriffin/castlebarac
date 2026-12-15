# frozen_string_literal: true

class CreateFormResponses < ActiveRecord::Migration[8.1]
  def change
    create_table :form_responses do |t|
      t.references :form, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.references :person, foreign_key: true
      t.string :email, null: false
      t.string :athlete_name, limit: 512
      t.integer :athlete_birth_year
      t.timestamps
    end

    create_table :form_answers do |t|
      t.references :form_response, null: false, foreign_key: { on_delete: :cascade }
      t.references :form_question, null: false, foreign_key: true
      t.references :form_option, foreign_key: true
      t.text :value
      t.timestamps
    end
  end
end
