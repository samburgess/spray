Rails.application.routes.draw do
  get "login", to: "sessions#new", as: :login
  get "auth/google_oauth2/callback", to: "sessions#create"
  post "auth/google_oauth2/callback", to: "sessions#create"
  get "auth/failure", to: "sessions#failure"
  delete "logout", to: "sessions#destroy", as: :logout

  resources :walls, only: %i[index show update] do
    resources :wall_admins, only: %i[create destroy]
    get "map", on: :member, defaults: { format: :json }
    resources :boulders, only: %i[index create update], defaults: { format: :json }
    resources :circuits, only: %i[index create], defaults: { format: :json }
  end

  get "up" => "rails/health#show", as: :rails_health_check
  root "walls#index"
end
