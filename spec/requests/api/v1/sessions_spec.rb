require 'swagger_helper'

RSpec.describe "Api::V1::Sessions", type: :request do
  let(:password) { "password123" }
  let(:user) { create(:user, password: password) }

  path '/api/v1/auth/login' do
    post('Login and receive JWT Token') do
      tags 'Authentication'
      consumes 'application/json'
      produces 'application/json'

      parameter name: :login_params, in: :body, schema: {
        type: :object,
        properties: {
          user: {
            type: :object,
            properties: {
              email: { type: :string, example: 'user@example.com' },
              password: { type: :string, example: 'password123' }
            },
            required: [ 'email', 'password' ]
          }
        }
      }

      response(200, 'successful', response: true) do
        let(:login_params) { { user: { email: user.email, password: password } } }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["message"]).to eq("Logged in successfully")
          expect(json["token"]).to be_present
          expect(response.headers["Authorization"]).to be_present
        end
      end

      response(401, 'unauthorized', response: true) do
        let(:login_params) { { user: { email: user.email, password: "wrongpassword" } } }
        run_test!
      end
    end
  end

  path '/api/v1/auth/logout' do
    delete('Logout to revoke JWT Token') do
      tags 'Authentication'
      security [ Bearer: [] ]
      parameter name: :Authorization, in: :header, type: :string
      produces 'application/json'

      response(200, 'successful', response: true) do
        before do
          post "/api/v1/auth/login", params: { user: { email: user.email, password: password } }, as: :json
          @token = response.headers["Authorization"]
        end
        let(:Authorization) { @token }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to eq("Logged out successfully")
        end
      end

      response(401, 'unauthorized', response: true) do
        context 'when JWT token is missing or invalid' do
          let(:Authorization) { '' }
          run_test! do |response|
            expect(JSON.parse(response.body)["message"]).to eq("JWT not found or expired")
          end
        end
      end
    end
  end

  describe "Integration: Token Revocation" do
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
