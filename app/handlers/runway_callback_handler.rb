# frozen_string_literal: true

class RunwayCallbackHandler
  def self.on_task_succeeded(async_task)
    save_result(async_task)
    broadcast_update(async_task, "succeeded")
  end

  def self.on_task_failed(async_task)
    save_result(async_task)
    broadcast_update(async_task, "failed")
  end

  def self.on_task_cancelled(async_task)
    broadcast_update(async_task, "cancelled")
  end

  def self.on_task_processing(async_task)
    broadcast_update(async_task, "processing")
  end

  private

  def self.save_result(async_task)
    generation = Generation.find_by(runway_task_id: async_task.runway_task_id)
    return unless generation

    result = generation.generation_result || generation.build_generation_result
    result.output = async_task.output if async_task.output
    result.failure = async_task.failure if async_task.failure
    result.failure_code = async_task.failure_code if async_task.failure_code
    result.save!
  end

  def self.broadcast_update(async_task, event)
    generation = Generation.find_by(runway_task_id: async_task.runway_task_id)
    return unless generation

    GenerationChannel.broadcast_to(
      generation,
      {
        status: async_task.status,
        output: async_task.output,
        failure: async_task.failure,
        failure_code: async_task.failure_code,
        event: event,
        updated_at: async_task.latest_polled_at&.iso8601
      }
    )
  end
end
