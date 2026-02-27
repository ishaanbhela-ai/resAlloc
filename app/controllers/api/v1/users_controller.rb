module Api
  module V1
    class UsersController < ApplicationController
      before_action :authenticate_user!
      before_action :authorize_admin!, only: [ :create, :destroy, :index ]

      def index
        users_relation = ::UserServices.new.get_all
        @pagy, @users = pagy(users_relation)

        render json: {
          data: @users,
          meta: {
            current_page: @pagy.page,
            per_page: @pagy.limit,
            total_pages: @pagy.pages,
            total_count: @pagy.count
          }
        }, status: :ok
      end

      def create
        user = ::UserServices.new.create_user(params: user_params)

        render json: user, status: :created
      end

      def destroy
        ::UserServices.new.delete_user(user_id: params[:id])

        render json: { message: "User deleted successfully" }, status: :ok
      end

      def show
        user = ::UserServices.new.current_user(user_id: current_user.id)

        render json: user, status: :ok
      end

      def update_password
        ::UserServices.new.update_password(current_user: current_user, params: update_pass_params)

        render json: { message: "Password updated successfully" }, status: :ok
      end

      private

      def user_params
        params.require(:name)
        params.require(:employee_id)
        params.require(:role)
        params.require(:email)
        params.require(:password)


        params.permit(
          :name,
          :employee_id,
          :role,
          :email,
          :password
        )
      end

      def update_pass_params
        params.require(:old_password)
        params.require(:new_password)
        params.require(:new_password_confirmation)

        params.permit(:old_password, :new_password, :new_password_confirmation)
      end
    end
  end
end
