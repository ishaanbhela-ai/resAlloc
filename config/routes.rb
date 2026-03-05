Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  devise_for :users, skip: [ :sessions, :registrations, :passwords ]

  # Health Check (No Auth)
  resource :health, controller: "rails/health", only: [ :show ], as: :rails_health_check

  namespace :api do
    namespace :v1 do
      devise_scope :user do
        resource :auth, controller: :sessions, only: [] do
          collection do
            post :login, action: :create
            delete :logout, action: :destroy
          end
        end
      end

      # 📋 Public: Resources
      resources :resources, only: [ :index, :show ]

      # 🏷️ Public: Resource Types
      resources :resource_types, only: [ :index, :show ]

      # 👤 User Profile (Singular resource acts on the current_user)
      resource :user, controller: :users, only: [ :show ] do
        patch :password, action: :update_password, on: :collection
      end

      # 📅 Bookings
      resources :bookings, only: [ :create ] do  # 'bookings_controller#create'
        collection do
          get :active
          get :history
        end
        member do
          patch :cancel
        end
      end

      # 🛡️ Admin Endpoints
      scope "admin" do
        # 👤 Admin: User Management (Now matches REST standards: /admin/users)
        resources :users, only: [ :index, :create, :destroy ]

        # 🏷️ Admin: Resource Types
        resources :resource_types, only: [ :create, :destroy ]

        # 🏢 Admin: Resources
        resources :resources, only: [ :create, :update, :destroy ]

        # 🛠️ Admin: Bookings
        resources :bookings, only: [] do
          collection do
            get :active, action: :admin_active
            get :history, action: :admin_history
          end
          member do
            patch :status, action: :update_status
            patch :checkin
          end
        end
      end
    end
  end
end
