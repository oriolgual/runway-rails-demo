# frozen_string_literal: true

namespace :runway_ml do
  desc "Sync existing Runway tasks from the API (requires RUNWAY_TASK_IDS env var)"
  task sync_tasks: :environment do
    api_secret = ENV["RUNWAY_API_SECRET"]
    task_ids_str = ENV["RUNWAY_TASK_IDS"]

    unless api_secret.present?
      warn "❌ RUNWAY_API_SECRET not set"
      next
    end

    unless task_ids_str.present?
      warn "ℹ️  RUNWAY_TASK_IDS not set. Skipping task sync."
      next
    end

    task_ids = task_ids_str.split(",").map(&:strip)
    synced_count = 0
    failed_count = 0

    puts "🔄 Syncing #{task_ids.count} Runway tasks..."

    task_ids.each do |task_id|
      begin
        # Fetch task from Runway API
        task = ::RunwayML.task_retrieve(task_id, api_secret: api_secret)

        # Find or create AsyncTask record
        async_task =
          ::RunwayML::AsyncTask.find_or_initialize_by(runway_task_id: task_id)

        # Update with current status
        async_task.status = task.status
        async_task.output = task.output if task.output.present?
        async_task.failure = task.failure if task.failure.present?
        async_task.failure_code =
          task.failure_code if task.failure_code.present?
        async_task.latest_polled_at = Time.current

        # Only schedule a polling job if task hasn't finished
        should_poll = !%w[SUCCEEDED FAILED CANCELLED].include?(task.status)

        async_task.save!

        # Find or create associated Generation record
        # Try to infer generation_type from the task, default to "text_to_video"
        generation = ::Generation.find_or_initialize_by(runway_task_id: task_id)

        # Set a default generation_type if it's a new record
        if generation.new_record?
          generation.generation_type = "text_to_video" # Default, can be updated manually
        end

        generation.save!

        if should_poll
          ::RunwayML::UpdateTaskJob.perform_later(async_task.id)
          puts "✅ Synced #{task_id} (#{task.status}) - polling scheduled"
        else
          puts "✅ Synced #{task_id} (#{task.status}) - finished, no polling needed"
        end

        synced_count += 1
      rescue => e
        warn "❌ Failed to sync task #{task_id}: #{e.message}"
        failed_count += 1
      end
    end

    puts "\n📊 Sync complete: #{synced_count} synced, #{failed_count} failed"
  end
end

# Hook into db:prepare to run sync if env var is set
if Rake::Task.task_defined?("db:prepare")
  Rake::Task["db:prepare"].enhance do
    Rake::Task["runway_ml:sync_tasks"].invoke if ENV["RUNWAY_TASK_IDS"].present?
  end
end
