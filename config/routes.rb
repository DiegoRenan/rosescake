Rails.application.routes.draw do
  devise_for :users
  devise_for :admin_users, path: "admin", skip: [ :registrations ]

  root "pages#home"

  resources :products, only: [ :index ]
  resources :cart_items, only: [ :create, :destroy ]
  resources :orders, only: [ :index, :show, :new, :create ]

  namespace :admin do
    root "dashboard#index"
    resources :products
    resources :categories
    resources :orders, only: [ :index, :show, :update ]
    resources :inquiries, only: [ :index, :show, :update ]
    resource :site_settings, only: [ :edit, :update ]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
