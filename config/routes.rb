Rails.application.routes.draw do
  root "pages#home"

  resources :products, only: [ :index ]
  resources :cart_items, only: [ :create, :destroy ]
  resources :inquiries, only: [ :new, :create ]
  resource :site_settings, only: [ :edit, :update ]

  get "up" => "rails/health#show", as: :rails_health_check
end
