Rails.application.routes.draw do
  get "login", to: "sessions#new", as: :login
  get "auth/google_oauth2/callback", to: "sessions#create"
  post "auth/google_oauth2/callback", to: "sessions#create"
  get "auth/failure", to: "sessions#failure"
  delete "logout", to: "sessions#destroy", as: :logout
  resources :users, only: :show

  resources :walls, only: %i[index show update] do
    post "holds", to: "wall_holds#create", defaults: { format: :json }, as: :new_hold_polygon
    resources :holds, controller: :wall_holds, only: %i[update destroy], defaults: { format: :json }
    resources :wall_admins, only: %i[create destroy]
    get "map", on: :member, defaults: { format: :json }
    resources :boulders, only: %i[index show create update destroy]
    resources :circuits, only: %i[index show create]
    post "boulders/:id/ascents", to: "ascents#create", defaults: { route_type: "Boulder" }, as: :boulder_ascents
    post "circuits/:id/ascents", to: "ascents#create", defaults: { route_type: "Circuit" }, as: :circuit_ascents
  end

  get "up" => "rails/health#show", as: :rails_health_check
  root "walls#index"
end
