Rails.application.routes.draw do
  root "campaigns#index"

  resources :campaigns, only: %i[index show new create] do
    member do
      post :dispatch
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
end
