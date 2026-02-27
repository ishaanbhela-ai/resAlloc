Rails.application.routes.draw do
  devise_for :users, skip: [ :sessions, :registrations, :passwords ]

  # 🩺 Health Check (No Auth)
  get "health", to: "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      devise_scope :user do
        post "auth/login", to: "sessions#create"
        delete "auth/logout", to: "sessions#destroy"
      end

      # 📋 Public: Resources
      get "resources", to: "resources#index"
      get "resources/:id", to: "resources#show"

      # 🏷️ Public: Resource Types
      get "resource_types", to: "resource_types#index"
      get "resource_types/:id", to: "resource_types#show"

      # 👤 User Profile
      get "user", to: "users#show"
      patch "user/password", to: "users#update_password"

      # 📅 Bookings
      post "bookings", to: "bookings#create"
      get "bookings/active", to: "bookings#active"
      get "bookings/history", to: "bookings#history"
      patch "bookings/:id/cancel", to: "bookings#cancel"

      # 🛡️ Admin Endpoints
      scope "admin" do
        # 👤 Admin: User Management
        post "user", to: "users#create"
        get "user", to: "users#index"
        delete "user/:id", to: "users#destroy"

        # 🏷️ Admin: Resource Types
        post "resource_types", to: "resource_types#create"
        delete "resource_types/:id", to: "resource_types#destroy"

        # 🏢 Admin: Resources
        post "resources", to: "resources#create"
        put "resources/:id", to: "resources#update"
        delete "resources/:id", to: "resources#destroy"

        # 🛠️ Admin: Bookings
        get "bookings/active", to: "bookings#admin_active"
        get "bookings/history", to: "bookings#admin_history"
        patch "bookings/:id/status", to: "bookings#update_status"
        patch "bookings/:id/checkin", to: "bookings#checkin"

        # 📊 Dashboard
        # get "dashboard/resources", to: "dashboards#resources"
        # get "dashboard/users", to: "dashboards#users"
      end
    end
  end
end
