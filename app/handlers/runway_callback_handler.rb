# frozen_string_literal: true

class RunwayCallbackHandler
  def self.on_task_succeeded(async_task)
    generation = Generation.find_by(runway_task_id: async_task.runway_task_id)
    return unless generation

    result = generation.generation_result || generation.build_generation_result
    result.output = async_task.output
    result.save!

    Rails.logger.info "✓ Generation #{generation.id} succeeded"
  end

  def self.on_task_failed(async_task)
    generation = Generation.find_by(runway_task_id: async_task.runway_task_id)
    return unless generation

    result = generation.generation_result || generation.build_generation_result
    result.failure = async_task.failure
    result.failure_code = async_task.failure_code
    result.save!

    Rails.logger.info "✗ Generation #{generation.id} failed: #{async_task.failure}"
  end

  def self.on_task_cancelled(async_task)
    generation = Generation.find_by(runway_task_id: async_task.runway_task_id)
    return unless generation

    Rails.logger.info "⊘ Generation #{generation.id} was cancelled"
  end
end
