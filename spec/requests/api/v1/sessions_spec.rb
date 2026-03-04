require 'rails_helper'

RSpec.describe "Api::V1::Sessions", type: :request do
  let(:password) { "password123" }
  let(:user) { create(:user, password: password) }

  describe "POST /api/v1/auth/login" do
    it "logs in successfully with valid credentials and returns a JWT token" do
      post "/api/v1/auth/login", params: { user: { email: user.email, password: password } }, as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["message"]).to eq("Logged in successfully")
      expect(json["token"]).to be_present
      expect(response.headers["Authorization"]).to be_present
    end

    it "returns 401 Unauthorized with invalid credentials" do
      post "/api/v1/auth/login", params: { user: { email: user.email, password: "wrongpassword" } }, as: :json
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "DELETE /api/v1/auth/logout" do
    it "logs out successfully with a valid JWT token" do
      # First, login to get the token
      post "/api/v1/auth/login", params: { user: { email: user.email, password: password } }, as: :json
      token = response.headers["Authorization"]

      # Now, logout using that token
      delete "/api/v1/auth/logout", headers: { "Authorization" => token }, as: :json

      puts response.body if response.status == 500
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to eq("Logged out successfully")
    end

    it "returns 401 Unauthorized if the JWT token is missing or invalid" do
      delete "/api/v1/auth/logout", as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(JSON.parse(response.body)["message"]).to eq("JWT not found or expired")
    end

    it "adds the JWT token to the Denylist, preventing future authenticated requests" do
      # 1. Login to get the token
      post "/api/v1/auth/login", params: { user: { email: user.email, password: password } }, as: :json
      token = response.headers["Authorization"]

      # 2. Make sure the token works initially (Optional but good for absolute proof)
      resource = create(:resource)
      valid_booking_payload = {
        resource_id: resource.id,
        start_time: 1.day.from_now.change(hour: 10, min: 0, sec: 0).iso8601,
        end_time: 1.day.from_now.change(hour: 11, min: 0, sec: 0).iso8601,
        purpose: "Valid Initial Booking"
      }
      post "/api/v1/bookings", params: valid_booking_payload, headers: { "Authorization" => token }, as: :json
      expect(response).to have_http_status(:created)

      # 3. Logout using that token (Revokes it)
      delete "/api/v1/auth/logout", headers: { "Authorization" => token }, as: :json
      expect(response).to have_http_status(:ok)

      # 4. Attempt to book another resource using the successfully revoked token
      valid_booking_payload[:purpose] = "Malicious Booking Attempt"
      post "/api/v1/bookings", params: valid_booking_payload, headers: { "Authorization" => token }, as: :json

      # 5. Assert it is mathematically blocked with 401 Unauthorized
      expect(response).to have_http_status(:unauthorized)
      expect(JSON.parse(response.body)["error"]).to eq("revoked token")
    end
  end
end
