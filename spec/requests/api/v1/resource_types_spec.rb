require 'swagger_helper'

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

  path '/api/v1/resource_types' do
    get('List Resource Types') do
      tags 'Resource Types'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"]).to be_an(Array)
          expect(json["meta"]).to include("current_page", "per_page", "total_pages", "total_count")
        end
      end

      response(401, 'unauthorized', response: true) do
        let(:Authorization) { '' }
        run_test!
      end
    end
  end

  path '/api/v1/resource_types/{id}' do
    get('Show Resource Type') do
      tags 'Resource Types'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:id) { resource_type.id }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }

        run_test! do |response|
          expect(JSON.parse(response.body)["type"]).to eq("Desktop")
        end
      end
    end
  end

  path '/api/v1/admin/resource_types' do
    post('Create Resource Type') do
      tags 'Admin: Resource Types'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'

      parameter name: :resource_type_params, in: :body, schema: {
        type: :object,
        properties: {
          type: { type: :string, example: 'Microphone' },
          schema_definition: { type: :object, example: { "wireless" => "string" } }
        },
        required: [ 'type', 'schema_definition' ]
      }

      response(201, 'created', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }
        let(:resource_type_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["type"]).to eq("Microphone")
        end
      end

      response(401, 'unauthorized: normal user', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }
        let(:resource_type_params) { valid_payload }

        run_test!
      end
    end
  end

  path '/api/v1/admin/resource_types/{id}' do
    delete('Delete Resource Type') do
      tags 'Admin: Resource Types'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:id) { resource_type.id }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
          expect(ResourceType.exists?(resource_type.id)).to be false
        end
      end
    end
  end
end
