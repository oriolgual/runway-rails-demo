# frozen_string_literal: true

class Generation < ApplicationRecord
  has_one :generation_result, dependent: :destroy
  has_one :async_task,
          class_name: "RunwayML::AsyncTask",
          foreign_key: :runway_task_id,
          primary_key: :runway_task_id

  # Active Storage attachments for uploads
  has_one_attached :image_file
  has_one_attached :audio_file
  has_one_attached :media_file

  TYPES = {
    text_to_video: "Text-to-Video",
    image_to_video: "Image-to-Video",
    character_performance: "Character Performance",
    sound_effect: "Sound Effect",
    speech_to_speech: "Speech-to-Speech",
    text_to_speech: "Text-to-Speech",
    voice_dubbing: "Voice Dubbing",
    voice_isolation: "Voice Isolation"
  }.freeze

  validates :generation_type,
            presence: true,
            inclusion: {
              in: TYPES.keys.map(&:to_s)
            }

  scope :recent, -> { order(created_at: :desc) }

  def type_label
    TYPES[generation_type.to_sym] || generation_type
  end

  def status
    return "Unknown" unless runway_task_id

    async_task&.status&.downcase || "unknown"
  end

  def completed?
    %w[succeeded failed cancelled].include?(status)
  end

  def succeeded?
    status == "succeeded"
  end

  def failed?
    status == "failed"
  end
end
