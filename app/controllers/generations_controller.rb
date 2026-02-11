# frozen_string_literal: true

class GenerationsController < ApplicationController
  before_action :setup_runway_rails, only: [ :create ]

  def index
    @generations = Generation.recent.limit(50)
  end

  def show
    @generation = Generation.find(params[:id])
  end

  def text_to_video
    @generation = Generation.new(generation_type: "text_to_video")
  end

  def image_to_video
    @generation = Generation.new(generation_type: "image_to_video")
  end

  def character_performance
    @generation = Generation.new(generation_type: "character_performance")
  end

  def sound_effect
    @generation = Generation.new(generation_type: "sound_effect")
  end

  def speech_to_speech
    @generation = Generation.new(generation_type: "speech_to_speech")
  end

  def text_to_speech
    @generation = Generation.new(generation_type: "text_to_speech")
  end

  def voice_dubbing
    @generation = Generation.new(generation_type: "voice_dubbing")
  end

  def voice_isolation
    @generation = Generation.new(generation_type: "voice_isolation")
  end

  def create
    generation_type = generation_params[:generation_type]

    async_task =
      case generation_type
      when "text_to_video"
        RunwayML.async_text_to_video(
          model: generation_params[:model] || "veo3.1",
          prompt_text: generation_params[:prompt_text],
          ratio: generation_params[:ratio] || "1280:720",
          duration: (generation_params[:duration] || 6).to_i
        )
      when "image_to_video"
        prompt_image =
          process_file_or_url(
            generation_params[:image_file],
            generation_params[:prompt_image]
          )
        RunwayML.async_image_to_video(
          model: generation_params[:model] || "gen4_turbo",
          prompt_image: prompt_image,
          prompt_text: generation_params[:prompt_text]
        )
      when "character_performance"
        RunwayML.async_character_performance(
          model: generation_params[:model] || "act_two",
          prompt_text: generation_params[:prompt_text]
        )
      when "sound_effect"
        RunwayML.async_sound_effect(
          model: generation_params[:model] || "eleven_text_to_sound_v2",
          prompt_text: generation_params[:prompt_text]
        )
      when "speech_to_speech"
        media =
          process_file_or_url(
            generation_params[:media_file],
            generation_params[:media]
          )
        RunwayML.async_speech_to_speech(
          model: generation_params[:model] || "eleven_multilingual_sts_v2",
          media: media,
          voice: generation_params[:voice] || "male"
        )
      when "text_to_speech"
        RunwayML.async_text_to_speech(
          model: generation_params[:model] || "eleven_multilingual_v2",
          prompt_text: generation_params[:prompt_text],
          voice: generation_params[:voice] || "voice_1"
        )
      when "voice_dubbing"
        audio =
          process_file_or_url(
            generation_params[:audio_file],
            generation_params[:audio_uri]
          )
        RunwayML.async_voice_dubbing(
          model: generation_params[:model] || "eleven_voice_dubbing",
          audio_uri: audio,
          target_lang: generation_params[:target_lang] || "es"
        )
      when "voice_isolation"
        audio =
          process_file_or_url(
            generation_params[:audio_file],
            generation_params[:audio_uri]
          )
        RunwayML.async_voice_isolation(
          model: generation_params[:model] || "eleven_voice_isolation",
          audio_uri: audio
        )
      end

    generation =
      Generation.create!(
        generation_type: generation_type,
        runway_task_id: async_task.runway_task_id
      )

    # Attach uploaded files if present
    if generation_params[:image_file].present?
      generation.image_file.attach(generation_params[:image_file])
    end
    if generation_params[:audio_file].present?
      generation.audio_file.attach(generation_params[:audio_file])
    end
    if generation_params[:media_file].present?
      generation.media_file.attach(generation_params[:media_file])
    end

    redirect_to root_path, notice: "Generation started!"
  rescue => e
    redirect_to root_path, alert: "Error: #{e.message}"
  end

  private

  def setup_runway_rails
    RunwayOnRails.configure_callbacks
  end

  def generation_params
    params.require(:generation).permit(
      :generation_type,
      :model,
      :prompt_text,
      :prompt_image,
      :ratio,
      :duration,
      :media,
      :voice,
      :audio_uri,
      :target_lang,
      :image_file,
      :audio_file,
      :media_file
    )
  end

  # Process a file upload or URL parameter
  # If a file is provided, return it (the RunwayML SDK will handle automatic upload)
  # If only a URL is provided, return the URL
  # Returns nil if neither is provided
  def process_file_or_url(file, url)
    return file if file.present?
    url.presence
  end
end
