require 'swagger_helper'

RSpec.describe "Api::V1::Users", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }

  path '/api/v1/user' do
    get('Get Current User Profile') do
      tags 'User Profile'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["id"]).to eq(user.id)
          expect(json["email"]).to eq(user.email)
          expect(json["employee_id"]).to eq(user.employee_id)
          expect(json).not_to have_key("encrypted_password") if !json.key?("encrypted_password")
        end
      end

      response(401, 'unauthorized', response: true) do
        let(:Authorization) { '' }
        run_test!
      end
    end
  end

  path '/api/v1/user/password' do
    patch('Update Password') do
      tags 'User Profile'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'

      parameter name: :password_params, in: :body, schema: {
        type: :object,
        properties: {
          old_password: { type: :string, example: 'password123' },
          new_password: { type: :string, example: 'new_secure_password' },
          new_password_confirmation: { type: :string, example: 'new_secure_password' }
        },
        required: [ 'old_password', 'new_password', 'new_password_confirmation' ]
      }

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }
        let(:password_params) do
          {
            old_password: "password123", # Uses the default factory_bot password
            new_password: "new_secure_password",
            new_password_confirmation: "new_secure_password"
          }
        end

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/updated successfully/)
        end
      end

      response(400, 'bad request: missing parameters', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }
        let(:password_params) do
          { old_password: "password123" }
        end

        run_test!
      end
    end
  end

  path '/api/v1/admin/users' do
    get('List All Users') do
      tags 'Admin: Users'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          create(:user)
        end

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"]).to be_an(Array)
          expect(json["meta"]).to include("current_page", "per_page", "total_pages", "total_count")
          expect(json["meta"]["total_count"]).to be >= 2
        end
      end
    end

    post('Create User') do
      tags 'Admin: Users'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'

      parameter name: :user_params, in: :body, schema: {
        type: :object,
        properties: {
          name: { type: :string, example: 'New John' },
          employee_id: { type: :string, example: 'EMP987' },
          role: { type: :string, example: 'USER' },
          email: { type: :string, example: 'john@example.com' },
          password: { type: :string, example: 'password123' }
        },
        required: [ 'name', 'employee_id', 'role', 'email', 'password' ]
      }

      let(:valid_payload) do
        {
          name: "New John",
          employee_id: "EMP987",
          role: "USER",
          email: "john@example.com",
          password: "password123"
        }
      end

      response(201, 'created', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in admin }
        let(:user_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["email"]).to eq("john@example.com")
        end
      end

      response(400, 'bad request: missing parameter', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in admin }
        let(:user_params) { valid_payload.except(:employee_id) }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to match(/param is missing/)
        end
      end

      response(401, 'unauthorized: normal user', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }
        let(:user_params) { valid_payload }

        run_test! do |response|
           expect(JSON.parse(response.body)["error"]).to match(/must be an ADMIN/)
        end
      end
    end
  end

  path '/api/v1/admin/users/{id}' do
    delete('Delete User') do
      tags 'Admin: Users'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @target_user = create(:user)
        end
        let(:id) { @target_user.id }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/deleted successfully/)
          expect(User.exists?(@target_user.id)).to be false
        end
      end
    end
  end
end
