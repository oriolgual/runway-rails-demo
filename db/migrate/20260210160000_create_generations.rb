# frozen_string_literal: true

class CreateGenerations < ActiveRecord::Migration[8.0]
  def change
    create_table :generations do |t|
      t.string :generation_type, null: false
      t.string :runway_task_id

      t.timestamps
    end

    add_index :generations, :runway_task_id

    create_table :generation_results do |t|
      t.references :generation, null: false, foreign_key: true
      t.json :output
      t.string :failure
      t.string :failure_code

      t.timestamps
    end
  end
end
