require 'swagger_helper'

RSpec.describe "Api::V1::Bookings", type: :request do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:resource) { create(:resource) }

  let(:start_time) { 1.day.from_now.change(hour: 10, min: 0, sec: 0) }
  let(:end_time) { 1.day.from_now.change(hour: 12, min: 0, sec: 0) }

  let(:valid_payload) do
    {
      resource_id: resource.id,
      start_time: start_time.iso8601,
      end_time: end_time.iso8601,
      purpose: "Team Sync"
    }
  end

  path '/api/v1/bookings' do
    post('Create Resource Booking') do
      tags 'Bookings'
      security [ Bearer: [] ]
      consumes 'application/json'
      produces 'application/json'

      parameter name: :booking_params, in: :body, schema: {
        type: :object,
        properties: {
          resource_id: { type: :string, format: :uuid },
          start_time: { type: :string, format: 'date-time' },
          end_time: { type: :string, format: 'date-time' },
          purpose: { type: :string, example: 'Team Sync' }
        },
        required: [ 'resource_id', 'start_time', 'end_time', 'purpose' ]
      }

      response(201, 'created', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }
        let(:booking_params) { valid_payload }

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["status"]).to eq("Pending")
          expect(json["resource_name"]).to eq(resource.name)
          expect(json["user_name"]).to eq(user.name)
        end
      end

      response(401, 'unauthorized: unauthenticated', response: true) do
        let(:Authorization) { '' }
        let(:booking_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to eq("You need to sign in or sign up before continuing.")
        end
      end

      response(401, 'unauthorized: admin block', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in admin }
        let(:booking_params) { valid_payload }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to eq("ADMIN's cannot perform this action.")
          expect(JSON.parse(response.body)["code"]).to eq("UNAUTHORIZED")
        end
      end
    end
  end

  path '/api/v1/bookings/active' do
    get('List Active Bookings for User') do
      tags 'Bookings'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in user
          @active_booking = create(:booking, user: user, resource: resource, status: "Approved")
        end

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"]).to be_an(Array)
          expect(json["data"].first["id"]).to eq(@active_booking.id)
          expect(json["meta"]).to include("page", "limit", "total")
        end
      end
    end
  end

  path '/api/v1/bookings/{id}/cancel' do
    patch('Cancel Booking') do
      tags 'Bookings'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in user
          @booking = create(:booking, user: user, status: "Pending")
        end
        let(:id) { @booking.id }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/cancelled successfully/)
          expect(Booking.exists?(@booking.id)).to be false

          history = History.find_by(original_booking_id: @booking.id)
          expect(history).not_to be_nil
          expect(history.status).to eq("Cancelled")
        end
      end

      response(401, 'unauthorized: different user', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          other_user = create(:user)
          sign_in other_user
          @booking = create(:booking, user: user, status: "Pending")
        end
        let(:id) { @booking.id }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to match(/can only cancel your own bookings/)
        end
      end
    end
  end

  path '/api/v1/bookings/history' do
    get('List Historical Bookings for User') do
      tags 'Bookings'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :status, in: :query, type: :string, required: false, description: 'Filter by Status (e.g. Utilized)'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in user
          @historical_booking = create(:history, user_id: user.id, resource_id: resource.id, status: "Utilized", start_time: 2.days.ago, end_time: 1.day.ago)
        end

        context 'without status filter' do
          let(:status) { nil }
          run_test! do |response|
            json = JSON.parse(response.body)
            expect(json["data"]).to be_an(Array)
            expect(json["data"].first["id"]).to eq(@historical_booking.original_booking_id)
            expect(json["data"].first["status"]).to eq("Utilized")
            expect(json["meta"]).to include("page", "limit", "total")
          end
        end

        context 'with status filter' do
          let(:status) { 'Utilized' }
          run_test! do |response|
             expect(JSON.parse(response.body)["data"].length).to eq(1)
          end
        end
      end
    end
  end

  path '/api/v1/admin/bookings/active' do
    get('List All Active Bookings for Admin') do
      tags 'Admin: Bookings'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @active_booking = create(:booking, status: "Approved")
        end

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"].first["id"]).to eq(@active_booking.id)
        end
      end

      response(401, 'unauthorized: normal user', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to eq("You must be an ADMIN to perform this action.")
        end
      end
    end
  end

  path '/api/v1/admin/bookings/history' do
    get('List All Historical Bookings for Admin') do
      tags 'Admin: Bookings'
      security [ Bearer: [] ]
      produces 'application/json'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @historical_booking = create(:history, user_id: user.id, resource_id: resource.id, status: "Cancelled", start_time: 3.days.ago, end_time: 2.days.ago)
        end

        run_test! do |response|
          json = JSON.parse(response.body)
          expect(json["data"]).to be_an(Array)
          expect(json["data"].first["id"]).to eq(@historical_booking.original_booking_id)
          expect(json["data"].first["status"]).to eq("Cancelled")
        end
      end

      response(401, 'unauthorized: normal user', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before { sign_in user }
        run_test!
      end
    end
  end

  path '/api/v1/admin/bookings/{id}/status' do
    patch('Update Booking Status') do
      tags 'Admin: Bookings'
      security [ Bearer: [] ]
      produces 'application/json'
      consumes 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'
      parameter name: :status_params, in: :body, schema: {
        type: :object,
        properties: {
          status: { type: :string, example: 'Approved' },
          rejection_reason: { type: :string, example: 'Not needed' }
        },
        required: [ 'status' ]
      }

      response(200, 'successful: approved', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @pending_booking = create(:booking, status: "Pending")
        end
        let(:id) { @pending_booking.id }
        let(:status_params) { { status: "Approved" } }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/status updated successfully/)
        end
      end

      response(200, 'successful: rejected', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @pending_booking = create(:booking, status: "Pending")
        end
        let(:id) { @pending_booking.id }
        let(:status_params) { { status: "Rejected", rejection_reason: "Test Reason" } }

        run_test! do |response|
          expect(JSON.parse(response.body)["message"]).to match(/status updated successfully/)
          expect(Booking.exists?(@pending_booking.id)).to be false

          history = History.find_by(original_booking_id: @pending_booking.id)
          expect(history).not_to be_nil
          expect(history.status).to eq("Rejected")
        end
      end

      response(400, 'bad request: missing reason', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @pending_booking = create(:booking, status: "Pending")
        end
        let(:id) { @pending_booking.id }
        let(:status_params) { { status: "Rejected" } }

        run_test! do |response|
          expect(JSON.parse(response.body)["error"]).to match(/Rejection reason is required/)
        end
      end
    end
  end

  path '/api/v1/admin/bookings/{id}/checkin' do
    patch('Check-in User to Booking') do
      tags 'Admin: Bookings'
      security [ Bearer: [] ]
      produces 'application/json'
      parameter name: :id, in: :path, type: :string, description: 'id'

      response(200, 'successful', response: true) do
        let(:Authorization) { 'Bearer mock' }
        before do
          sign_in admin
          @approved_booking = create(:booking, status: "Approved", start_time: Time.current)
        end
        let(:id) { @approved_booking.id }

        run_test! do |response|
          expect(JSON.parse(response.body)["status"]).to eq("utilized")
        end
      end
    end
  end
end
