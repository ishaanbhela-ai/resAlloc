require 'rails_helper'

RSpec.describe "Api::V1::ResourceTypes", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let!(:resource_type) { create(:resource_type, type: "Desktop", schema_definition: { "gpu" => "string" }) }

  let(:valid_payload) do
    {
      type: "Microphone",
      schema_definition: {
        "wireless" => "string",
        "range_meters" => "number"
      }
    }
  end

  describe "GET /api/v1/resource_types" do
    context "when unauthenticated" do
      it "returns 401 Unauthorized" do
        get "/api/v1/resource_types", as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as any user" do
      before { sign_in user }

      it "returns 200 OK and paginated resource types" do
        get "/api/v1/resource_types", as: :json
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"]).to be_an(Array)
        expect(json["meta"]).to include("current_page", "per_page", "total_pages", "total_count")
      end
    end
  end

  describe "GET /api/v1/resource_types/:id" do
    before { sign_in user }

    it "returns 200 OK and the resource type data" do
      get "/api/v1/resource_types/#{resource_type.id}", as: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["type"]).to eq("Desktop")
    end
  end

  describe "POST /api/v1/admin/resource_types" do
    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 401 Unauthorized" do
        post "/api/v1/admin/resource_types", params: valid_payload, as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "creates the Resource Type and returns 201 Created" do
        post "/api/v1/admin/resource_types", params: valid_payload, as: :json
        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["type"]).to eq("Microphone")
      end
    end
  end

  describe "DELETE /api/v1/admin/resource_types/:id" do
    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "deletes the Resource Type and returns 200 OK" do
        delete "/api/v1/admin/resource_types/#{resource_type.id}", as: :json
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
        expect(ResourceType.exists?(resource_type.id)).to be false
      end
    end
  end
end
