# frozen_string_literal: true

require "runway_rails"

RunwayML::Rails.configure do |config|
  config.callback_handler_class = "RunwayCallbackHandler"
  config.async_job_queue = :default
end
