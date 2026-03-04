module Api
  module V1
    class SessionsController < Devise::SessionsController
      skip_before_action :verify_signed_out_user, only: :destroy
      skip_before_action :verify_authenticity_token, only: :create, raise: false
      respond_to :json

      private

      def respond_with(resource, _opts = {})
        token = request.env["warden-jwt_auth.token"] || response.headers["Authorization"]&.split(" ")&.last
        render json: { message: "Logged in successfully", token: token, user: resource }, status: :ok
      end

      def respond_to_on_destroy(non_navigational_status: :no_content)
        if request.headers["Authorization"].blank?
          render json: { message: "JWT not found or expired" }, status: :unauthorized
          return
        end

        render json: { message: "Logged out successfully" }, status: :ok
      end
    end
  end
end
