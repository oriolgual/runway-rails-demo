# frozen_string_literal: true

class CreateRunwayMlAsyncTasks < ActiveRecord::Migration[8.0]
  def change
    create_table :runway_ml_async_tasks do |t|
      t.string :runway_task_id, null: false
      t.string :status, null: false, default: "QUEUED"
      t.json :output
      t.string :failure
      t.string :failure_code
      t.datetime :latest_polled_at

      t.timestamps
    end

    add_index :runway_ml_async_tasks, :runway_task_id, unique: true
  end
end
