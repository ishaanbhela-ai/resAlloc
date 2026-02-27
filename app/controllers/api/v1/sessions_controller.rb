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

      def respond_to_on_destroy
        jwt_payload = JWT.decode(request.headers["Authorization"].split(" ").last,
                                 Rails.application.credentials.devise_jwt_secret_key).first
        current_user = UserServices.new.current_user(user_id: jwt_payload["sub"])
        render json: { message: "Logged out successfully" }, status: :ok
      rescue
        render json: { message: "JWT not found or expired" }, status: :unauthorized
      end
    end
  end
end
