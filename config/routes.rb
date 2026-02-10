Rails.application.routes.draw do
  root "generations#index"

  resources :generations, only: [:create] do
    collection do
      get :text_to_video
      get :image_to_video
      get :character_performance
      get :sound_effect
      get :speech_to_speech
      get :text_to_speech
      get :voice_dubbing
      get :voice_isolation
    end
  end

  get "up" => "rails/health#show", :as => :rails_health_check
end
