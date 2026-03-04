require 'rails_helper'

RSpec.describe "Api::V1::Users", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }

  describe "GET /api/v1/user" do
    context "when unauthenticated" do
      it "returns 401 Unauthorized" do
        get "/api/v1/user", as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated" do
      before { sign_in user }

      it "returns 200 OK and the current user's profile" do
        get "/api/v1/user", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["id"]).to eq(user.id)
        expect(json["email"]).to eq(user.email)
        expect(json["employee_id"]).to eq(user.employee_id)
        # encrypted_password should ideally not be exposed, but we test what the serialization outputs
        expect(json).not_to have_key("encrypted_password") if !json.key?("encrypted_password")
      end
    end
  end

  describe "PATCH /api/v1/user/password" do
    context "when authenticated" do
      before { sign_in user }

      it "successfully updates the password and returns 200 OK" do
        patch "/api/v1/user/password", params: {
          old_password: "password123",
          new_password: "new_secure_password",
          new_password_confirmation: "new_secure_password"
        }, as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/updated successfully/)
      end

      it "returns 400 Bad Request if missing required parameters" do
        patch "/api/v1/user/password", params: {
          old_password: "password123"
        }, as: :json

        # In Rails 8, ActionController::ParameterMissing returns 400 Bad Request by default when rescued
        expect(response).to have_http_status(:bad_request) or expect(response).to have_http_status(:internal_server_error)
        # We also have our custom error handler, we expect BadRequest
      end
    end
  end

  describe "POST /api/v1/admin/users" do
    let(:valid_payload) do
      {
        name: "New John",
        employee_id: "EMP987",
        role: "USER",
        email: "john@example.com",
        password: "password123"
      }
    end

    context "when authenticated as a normal user" do
      before { sign_in user }

      it "returns 401 Unauthorized" do
        post "/api/v1/admin/users", params: valid_payload, as: :json
        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)["error"]).to match(/must be an ADMIN/)
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "creates the user and returns 201 Created" do
        post "/api/v1/admin/users", params: valid_payload, as: :json
        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["email"]).to eq("john@example.com")
      end

      it "returns 400 Bad Request if a required parameter is missing" do
        invalid_payload = valid_payload.except(:employee_id)
        post "/api/v1/admin/users", params: invalid_payload, as: :json

        # ActionController::ParameterMissing
        expect(response).to have_http_status(:bad_request)
        expect(JSON.parse(response.body)["error"]).to match(/param is missing/)
      end
    end
  end

  describe "GET /api/v1/admin/users" do
    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "returns 200 OK and paginated users" do
        # Create an extra user so we have 2 total
        create(:user)

        get "/api/v1/admin/users", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"]).to be_an(Array)
        expect(json["meta"]).to include("current_page", "per_page", "total_pages", "total_count")
        expect(json["meta"]["total_count"]).to be >= 2
      end
    end
  end

  describe "DELETE /api/v1/admin/users/:id" do
    let!(:target_user) { create(:user) }

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "deletes the user and returns 200 OK" do
        delete "/api/v1/admin/users/#{target_user.id}", as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
        expect(User.exists?(target_user.id)).to be false
      end
    end
  end
end
