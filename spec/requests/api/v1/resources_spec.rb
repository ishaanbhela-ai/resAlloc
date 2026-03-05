require 'swagger_helper'

RSpec.describe "Api::V1::Resources", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:resource_type) { create(:resource_type, type: "Laptop", schema_definition: { "ram" => "number" }) }
  let!(:resource_model) { create(:resource, resource_type: resource_type, name: "Dell XPS", properties: { "ram" => 16 }) }

  let(:valid_payload) do
    {
      name: "MacBook Pro",
      resource_type_id: resource_type.id,
      location: "Building A",
      description: "M3 Max Chip",
      properties: { "ram" => 32 }
    }
  end

  path '/api/v1/resources' do
    get('List Resources') do
      tags 'Resources'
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

  path '/api/v1/resources/{id}' do
    get('Show Resource') do
      tags 'Resources'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:id) { resource_model.id }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }

        run_test! do |response|
          expect(JSON.parse(response.body)["name"]).to eq("Dell XPS")
        end
      end

      response(404, 'not found', response: true) do
        let(:id) { '99999' }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }
        run_test!
      end
    end
  end

  path '/api/v1/admin/resources' do
    post('Create Resource') do
      tags 'Admin: Resources'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'

      parameter name: :resource_params, in: :body, schema: {
        type: :object,
        properties: {
          name: { type: :string, example: 'MacBook Pro' },
          resource_type_id: { type: :string, format: :uuid },
          location: { type: :string, example: 'Building A' },
          description: { type: :string, example: 'M3 Max Chip' },
          properties: { type: :object, example: { "ram" => 32 } }
        },
        required: [ 'name', 'resource_type_id', 'location', 'properties' ]
      }

      response(201, 'created', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }
        let(:resource_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/created successfully/)
        end
      end

      response(400, 'bad request: missing parameter', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }
        let(:resource_params) { valid_payload.except(:location) }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to match(/param is missing/)
        end
      end

      response(401, 'unauthorized: normal user', response: true) do
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in user }
        let(:resource_params) { valid_payload }
        run_test!
      end
    end
  end

  path '/api/v1/admin/resources/{id}' do
    put('Update Resource') do
      tags 'Admin: Resources'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'
      parameter name: :resource_params, in: :body, schema: {
        type: :object,
        properties: {
          name: { type: :string },
          resource_type_id: { type: :string, format: :uuid },
          location: { type: :string },
          description: { type: :string },
          properties: { type: :object }
        }
      }

      response(200, 'successful', response: true) do
        let(:id) { resource_model.id }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }
        let(:resource_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/updated successfully/)
        end
      end
    end

    delete('Delete Resource') do
      tags 'Admin: Resources'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:id) { resource_model.id }
        let(:Authorization) { 'Bearer mock_token' }
        before { sign_in admin }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
          expect(Resource.exists?(resource_model.id)).to be false
        end
      end
    end
  end
end
