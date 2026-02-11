# frozen_string_literal: true

class GenerationChannel < ApplicationCable::Channel
  def subscribed
    generation = Generation.find_by(id: params[:generation_id])
    if generation
      stream_for generation
    else
      reject
    end
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
  end
end
