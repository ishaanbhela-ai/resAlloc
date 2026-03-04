require 'rails_helper'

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

  describe "POST /api/v1/bookings" do
    context "when user is entirely unauthenticated" do
      it "returns a 401 Unauthorized" do
        post "/api/v1/bookings", params: valid_payload, as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)["error"]).to eq("You need to sign in or sign up before continuing.")
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "is blocked by authorize_user! and returns 401 Unauthorized" do
        post "/api/v1/bookings", params: valid_payload, as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)["error"]).to eq("ADMIN's cannot perform this action.")
        expect(JSON.parse(response.body)["code"]).to eq("UNAUTHORIZED")
      end
    end

    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "successfully hits the Service logic and returns 201 Created" do
        post "/api/v1/bookings", params: valid_payload, as: :json

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["status"]).to eq("Pending")
        expect(json["resource_name"]).to eq(resource.name)
        expect(json["user_name"]).to eq(user.name)
      end
    end
  end

  describe "GET /api/v1/bookings/active" do
    let!(:active_booking) { create(:booking, user: user, resource: resource, status: "Approved") }

    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 200 OK and a paginated list of active bookings" do
        get "/api/v1/bookings/active", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)

        expect(json["data"]).to be_an(Array)
        expect(json["data"].first["id"]).to eq(active_booking.id)
        expect(json["meta"]).to include("page", "limit", "total")
      end
    end
  end

  describe "POST /api/v1/bookings/:id/cancel" do
    let!(:booking) { create(:booking, user: user, status: "Pending") }

    context "when authenticated as the booking OWNER" do
      before { sign_in user }

      it "cancels the booking and returns 200 OK" do
        patch "/api/v1/bookings/#{booking.id}/cancel", as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/cancelled successfully/)

        # Check if the booking actually got removed from the active table
        expect(Booking.exists?(booking.id)).to be false

        # Check if it was successfully archived into the History table
        history = History.find_by(original_booking_id: booking.id)
        expect(history).not_to be_nil
        expect(history.status).to eq("Cancelled")
      end
    end

    context "when authenticated as a DIFFERENT user" do
      let(:other_user) { create(:user) }
      before { sign_in other_user }

      it "returns 401 Unauthorized" do
        patch "/api/v1/bookings/#{booking.id}/cancel", as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)["error"]).to match(/can only cancel your own bookings/)
      end
    end
  end

  describe "GET /api/v1/bookings/history" do
    let!(:historical_booking) { create(:history, user_id: user.id, resource_id: resource.id, status: "Utilized", start_time: 2.days.ago, end_time: 1.day.ago) }

    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 200 OK and a paginated list of the user's historical bookings" do
        get "/api/v1/bookings/history", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)

        expect(json["data"]).to be_an(Array)
        expect(json["data"].first["id"]).to eq(historical_booking.original_booking_id)
        expect(json["data"].first["status"]).to eq("Utilized")
        expect(json["meta"]).to include("page", "limit", "total")
      end

      it "accepts a status filter for valid historical statuses" do
        get "/api/v1/bookings/history", params: { status: "Utilized" }, as: :json
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["data"].length).to eq(1)
      end
    end
  end

  describe "GET /api/v1/admin/bookings/active" do
    let!(:active_booking) { create(:booking, status: "Approved") }

    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 401 Unauthorized" do
        get "/api/v1/admin/bookings/active", as: :json
        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)["error"]).to eq("You must be an ADMIN to perform this action.")
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "returns 200 OK and a list of all active bookings" do
        get "/api/v1/admin/bookings/active", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["data"].first["id"]).to eq(active_booking.id)
      end
    end
  end

  describe "GET /api/v1/admin/bookings/history" do
    let!(:historical_booking) { create(:history, user_id: user.id, resource_id: resource.id, status: "Cancelled", start_time: 3.days.ago, end_time: 2.days.ago) }

    context "when authenticated as a normal USER" do
      before { sign_in user }

      it "returns 401 Unauthorized" do
        get "/api/v1/admin/bookings/history", as: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "returns 200 OK and a paginated list of ALL historical bookings" do
        get "/api/v1/admin/bookings/history", as: :json

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)

        expect(json["data"]).to be_an(Array)
        expect(json["data"].first["id"]).to eq(historical_booking.original_booking_id)
        expect(json["data"].first["status"]).to eq("Cancelled")
      end
    end
  end

  describe "PATCH /api/v1/admin/bookings/:id/status" do
    let!(:pending_booking) { create(:booking, status: "Pending") }

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "approves the booking and returns 200 OK" do
        patch "/api/v1/admin/bookings/#{pending_booking.id}/status", params: { status: "Approved" }, as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/status updated successfully/)
      end

      it "rejects the booking and returns 200 OK" do
        patch "/api/v1/admin/bookings/#{pending_booking.id}/status", params: { status: "Rejected", rejection_reason: "Test Reason" }, as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to match(/status updated successfully/)

        # Check if the booking actually got removed from the active table
        expect(Booking.exists?(pending_booking.id)).to be false

        # Check if it was successfully archived into the History table
        history = History.find_by(original_booking_id: pending_booking.id)
        expect(history).not_to be_nil
        expect(history.status).to eq("Rejected")
      end

      it "returns 400 BadRequest if rejecting without a reason" do
        patch "/api/v1/admin/bookings/#{pending_booking.id}/status", params: { status: "Rejected" }, as: :json

        expect(response).to have_http_status(:bad_request)
        expect(JSON.parse(response.body)["error"]).to match(/Rejection reason is required/)
      end
    end
  end

  describe "PATCH /api/v1/admin/bookings/:id/checkin" do
    let!(:approved_booking) { create(:booking, status: "Approved", start_time: Time.current) }

    context "when authenticated as an ADMIN" do
      before { sign_in admin }

      it "checks in the booking and returns 200 OK" do
        patch "/api/v1/admin/bookings/#{approved_booking.id}/checkin", as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["status"]).to eq("utilized")
      end
    end
  end
end
