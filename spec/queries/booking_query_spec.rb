require 'rails_helper'

RSpec.describe BookingQuery do
  let(:query) { BookingQuery.new }
  let(:resource) { create(:resource) }
  let(:user) { create(:user) }

  describe '#get_active_bookings_for_resource' do
    it 'returns bookings for the resource that are Pending or Approved' do
      b1 = create(:booking, resource: resource, status: "Pending")
      b2 = create(:booking, resource: resource, status: "Approved")

      # Different resource entirely
      b4 = create(:booking, status: "Pending")

      result = query.get_active_bookings_for_resource(resource_id: resource.id)

      expect(result.length).to eq(2)
      expect(result).to include(b1, b2)
      expect(result).not_to include(b4)
    end
  end

  describe '#list_all_active_bookings' do
    let!(:b_pending) { create(:booking, user: user, resource: resource, status: "Pending", start_time: 1.day.from_now) }
    let!(:b_approved) { create(:booking, user: user, resource: resource, status: "Approved", start_time: 2.days.from_now) }
    let!(:other_user) { create(:user) }
    let!(:other_resource) { create(:resource) }
    let!(:b_other) { create(:booking, user: other_user, resource: other_resource, status: "Pending", start_time: 3.days.from_now) }

    it 'returns all active bookings sorted by start_time ascending when no filters are applied' do
      result = query.list_all_active_bookings
      expect(result.length).to eq(3)
      # Assert sorting (Ascending)
      expect(result.first).to eq(b_pending)
      expect(result.last).to eq(b_other)
    end

    it 'filters correctly by user_id' do
      result = query.list_all_active_bookings(user_id: user.id)
      expect(result).to include(b_pending, b_approved)
      expect(result).not_to include(b_other)
    end

    it 'filters correctly by resource_id' do
      result = query.list_all_active_bookings(resource_id: resource.id)
      expect(result).to include(b_pending, b_approved)
      expect(result).not_to include(b_other)
    end

    it 'filters correctly by status' do
      result = query.list_all_active_bookings(status: "Approved")
      expect(result.length).to eq(1)
      expect(result).to include(b_approved)
      expect(result).not_to include(b_pending, b_other)
    end

    it 'chains multiple filters together' do
      result = query.list_all_active_bookings(resource_id: resource.id, status: "Approved")
      expect(result.length).to eq(1)
      expect(result.first).to eq(b_approved)
    end
  end

  describe '#list_user_history_bookings' do
    let!(:history_cancelled) { create(:history, user_id: user.id, resource_id: resource.id, status: "Cancelled", start_time: 1.day.ago) }
    let!(:history_utilized) { create(:history, user_id: user.id, resource_id: resource.id, status: "Utilized", start_time: 2.days.ago) }

    let!(:other_user) { create(:user) }
    let!(:history_other) { create(:history, user_id: other_user.id, resource_id: resource.id, status: "Cancelled", start_time: 3.days.ago) }

    it 'returns historys strictly for that user, sorted by start_time DESCENDING' do
      result = query.list_user_history_bookings(user.id)

      expect(result.length).to eq(2)
      expect(result).not_to include(history_other)

      # Assert sorting (Descending)
      expect(result.first).to eq(history_cancelled) # 1.day.ago is more recent than 2.days.ago
      expect(result.last).to eq(history_utilized)
    end

    it 'chains status filter correctly' do
      result = query.list_user_history_bookings(user.id, status: "Utilized")
      expect(result.length).to eq(1)
      expect(result.first).to eq(history_utilized)
    end
  end

  describe '#get_expired_approved_bookings' do
    it 'returns ONLY Approved bookings whose start_time is at least 15 minutes strictly in the past' do
      current_time = Time.current

      # Expired: Started 20 minutes ago
      b_expired = create(:booking, status: "Approved", start_time: current_time - 20.minutes)

      # Not expired yet: Started 10 minutes ago
      b_active = create(:booking, status: "Approved", start_time: current_time - 10.minutes)

      # Future: Starts in 1 day
      b_future = create(:booking, status: "Approved", start_time: current_time + 1.day)

      # Wrong status: Started 20 mins ago but is PENDING
      b_pending = create(:booking, status: "Pending", start_time: current_time - 20.minutes)

      result = query.get_expired_approved_bookings(current_time: current_time)

      expect(result.length).to eq(1)
      expect(result).to include(b_expired)
      expect(result).not_to include(b_active, b_future, b_pending)
    end
  end
  describe '#update_booking_status' do
    let(:booking) { create(:booking, status: "Pending") }

    it 'updates the booking status' do
      query.update_booking_status(booking, "Approved")
      expect(booking.reload.status).to eq("Approved")
    end

    it 'raises an error for invalid status values due to model validations' do
      expect {
        query.update_booking_status(booking, "InvalidStatus")
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
