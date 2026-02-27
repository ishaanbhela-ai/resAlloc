require 'rails_helper'

RSpec.describe "Api::V1::Resources", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:resource_type) { create(:resource_type, type: "Laptop", schema_definition: { "ram" => "number" }) }
  let!(:resource) { create(:resource, resource_type: resource_type, name: "Dell XPS", properties: { "ram" => 16 }) }

  let(:valid_payload) do
    {
      name: "MacBook Pro",
      resource_type_id: resource_type.id,
      location: "Building A",
      description: "M3 Max Chip",
      properties: { "ram" => 32 }
    }
  end

  describe "GET /api/v1/resources" do
    context "when unauthenticated" do
      it "returns 401 Unauthorized" do
        get "/api/v1/resources", as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as any user" do
      before { sign_in user }

      it "returns 200 OK and paginated resources" do
        get "/api/v1/resources", as: :json
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"]).to be_an(Array)
        expect(json["meta"]).to include("current_page", "per_page", "total_pages", "total_count")
      end
    end
  end

  describe "GET /api/v1/resources/:id" do
    before { sign_in user }

    it "returns 200 OK and the resource data" do
      get "/api/v1/resources/#{resource.id}", as: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["name"]).to eq("Dell XPS")
    end

    it "returns 404 Not Found for a bad ID" do
      get "/api/v1/resources/99999", as: :json
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/v1/admin/resources" do
    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 401 Unauthorized" do
        post "/api/v1/admin/resources", params: valid_payload, as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "creates the resource and returns 201 Created" do
        post "/api/v1/admin/resources", params: valid_payload, as: :json
        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["message"]).to match(/created successfully/)
      end

      it "returns ActionController::ParameterMissing if a field like location is missing" do
        invalid_payload = valid_payload.except(:location)
        post "/api/v1/admin/resources", params: invalid_payload, as: :json
        expect(response).to have_http_status(:bad_request)
        expect(JSON.parse(response.body)["error"]).to match(/param is missing/)
      end
    end
  end

  describe "PUT /api/v1/admin/resources/:id" do
    before { sign_in admin }

    it "updates the resource and returns 200 OK" do
      put "/api/v1/admin/resources/#{resource.id}", params: valid_payload, as: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to match(/updated successfully/)
    end
  end

  describe "DELETE /api/v1/admin/resources/:id" do
    before { sign_in admin }

    it "deletes the resource and returns 200 OK" do
      delete "/api/v1/admin/resources/#{resource.id}", as: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
      expect(Resource.exists?(resource.id)).to be false
    end
  end
end
