# frozen_string_literal: true

# Runway On Rails Configuration
# The callback handler will be configured when first used
# in the GenerationsController

module RunwayOnRails
  def self.configure_callbacks
    return if @configured

    if defined?(RunwayML::Rails)
      begin
        RunwayML::Rails.configure do |config|
          config.callback_handler_class = "RunwayCallbackHandler"
        end

        # Subscribe to notifications for logging
        ActiveSupport::Notifications.subscribe(
          "runway_ml.task.succeeded"
        ) do |name, start_time, end_time, id, payload|
          Rails.logger.info "📢 Task #{payload[:async_task].runway_task_id} succeeded"
        end

        ActiveSupport::Notifications.subscribe(
          "runway_ml.task.failed"
        ) do |name, start_time, end_time, id, payload|
          Rails.logger.info "📢 Task #{payload[:async_task].runway_task_id} failed"
        end

        ActiveSupport::Notifications.subscribe(
          "runway_ml.task.cancelled"
        ) do |name, start_time, end_time, id, payload|
          Rails.logger.info "📢 Task #{payload[:async_task].runway_task_id} cancelled"
        end

        @configured = true
      rescue => e
        Rails.logger.warn "⚠️  Failed to configure runway-rails: #{e.message}"
      end
    end
  end
end
