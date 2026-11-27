Rails.application.routes.draw do
  # Email preview inbox in development (Devise confirmation, reset, etc.)
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

  devise_for :users, controllers: { registrations: "users/registrations", omniauth_callbacks: "users/omniauth_callbacks" }
  devise_for :admin_users, path: "admin", skip: [ :registrations ]

  root "pages#home"

  resource :theme, only: :update
  resource :font_size, only: :update

  resources :products, only: [ :index, :show ]
  resources :cart_items, only: [ :create, :update, :destroy ]
  resources :orders, only: [ :index, :show, :new, :create ] do
    # "Pedir de novo": puts the order's items back in the cart.
    resource :repeat, only: [ :create ], controller: "order_repeats"
  end
  # "Minha conta": a hub with links to the customer's orders, details and addresses.
  resource :account, only: :show
  # "Meus endereços". `default` makes one the address checkout starts from.
  resources :addresses, except: :show do
    patch :default, on: :member
  end
  # Bolo personalizado: pedido de orçamento, sem precisar de conta.
  resources :inquiries, only: [ :new, :create ]

  namespace :admin do
    root "dashboard#index"
    resources :products, except: :destroy do
      # Products are archived, never deleted: old orders still point at them.
      # Archived products have their own list; restoring is DELETE on the archive.
      get :archived, on: :collection
      resource :archive, only: %i[create destroy], controller: "product_archives"
      resources :components, only: %i[create destroy], controller: "product_components"
      # Try the product at another weight; nothing is saved.
      resource :simulation, only: :show, controller: "product_simulations" do
        # The simulation on a sheet to print, its amounts editable first.
        get :print, action: :printable
      end
    end
    resources :categories
    # What products are good for ("Casamento"); ticked on the product form.
    resources :tags, except: :show
    # Slides of the home banner: text and button are HTML over the photo.
    resources :banner_slides, except: :show do
      member do
        patch :move
        patch :toggle
      end
    end
    resources :orders, only: [ :index, :show, :new, :create, :update ] do
      resources :items, only: %i[create destroy], controller: "order_items"
      resource :cost_calculation, only: [ :create ]
      resource :shopping_list, only: [ :show ]
    end
    resources :inquiries, only: [ :index, :show, :update ]
    # Orders laid out by event date, a month at a time (`?month=2026-10`).
    resource :calendar, only: :show
    resource :site_settings, only: [ :edit, :update ]
    # Each settings card opens its own page (the cards are `edit`).
    get "site_settings/:section", to: "site_settings#edit", as: :site_settings_section,
        constraints: { section: /logo|banner|contato|custos|medidas-caseiras/ }
    resources :measure_conversions, only: %i[create update destroy]

    resources :ingredients
    # "Nova receita" from the ingredients page: a draft in the session collects
    # ingredients while the admin searches and filters there; `show` is the
    # review screen, where amounts and the name are filled in and the recipe
    # is created (`completion`).
    resource :recipe_draft, only: %i[show create destroy] do
      resources :items, only: %i[create destroy], controller: "recipe_draft_items"
      resource :completion, only: :create, controller: "recipe_draft_completions"
    end
    resources :ingredient_categories, except: [ :show ]
    resources :purchases, except: [ :show ]
    resources :recipes do
      resources :items, only: %i[create edit update destroy], controller: "recipe_items"
      # Marking a recipe incomplete when products already use it is confirmed on
      # its own screen, which lists those products first.
      resource :status_change, only: %i[new create], controller: "recipe_status_changes"
      # Try the recipe at another yield; nothing is saved.
      resource :simulation, only: :show, controller: "recipe_simulations" do
        get :print, action: :printable
      end
    end
    resources :recipe_categories, except: [ :show ]
    resources :indirect_costs, except: [ :show ]
  end

  get "up" => "health#show", as: :rails_health_check
end
