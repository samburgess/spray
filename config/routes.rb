Rails.application.routes.draw do
  resources :walls, only: %i[index show] do
    get "map", on: :member, defaults: { format: :json }
    resources :boulders, only: %i[index create], defaults: { format: :json }
  end

  get "up" => "rails/health#show", as: :rails_health_check
  root "walls#index"
end
