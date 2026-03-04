require 'rails_helper'

RSpec.describe BookingServices, type: :model do
  let(:user) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:resource) { create(:resource) }
  let(:service) { BookingServices.new }

  describe '#create_booking' do
    let(:start_time) { 1.day.from_now.change(hour: 10, min: 0, sec: 0) }
    let(:end_time) { 1.day.from_now.change(hour: 12, min: 0, sec: 0) }

    let(:valid_params) do
      {
        resource_id: resource.id,
        start_time: start_time.iso8601,
        end_time: end_time.iso8601,
        purpose: "Team meeting"
      }
    end

    context 'when all conditions are met' do
      it 'successfully creates a pending booking' do
        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to change(Booking, :count).by(1)

        booking = Booking.last
        expect(booking.status).to eq("Pending")
        expect(booking.user).to eq(user)
        expect(booking.resource).to eq(resource)
      end
    end

    context 'when time validations fail' do
      it 'raises an error is either time is nil' do
        valid_params[:start_time] = nil
        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /Invalid time format./)
      end

      it 'raises an error is start time is greater than end time' do
        valid_params[:start_time] = (Time.zone.parse(valid_params[:end_time]) + 1.hour).iso8601
        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /End time cannot be before start time/)
      end

      it 'raises an error if booking is in the past' do
        valid_params[:start_time] = 1.minute.ago.iso8601

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /cannot be in the past/)
      end

      it 'raises an error if booking is not strictly on the hour' do
        valid_params[:start_time] = 1.day.from_now.change(hour: 10, min: 30, sec: 0).iso8601

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /on the top of the hour/)
      end

      it 'raises an error if booking duration is not a multiple of 1 hour' do
        valid_params[:end_time] = 1.day.from_now.change(hour: 11, min: 15, sec: 0).iso8601

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /multiples of 1 hour/)
      end

      it 'raises an error if booking is outside 9 AM to 5 PM window' do
        # Testing a booking at 8 AM
        valid_params[:start_time] = 1.day.from_now.change(hour: 8, min: 0, sec: 0).iso8601
        valid_params[:end_time] = 1.day.from_now.change(hour: 9, min: 0, sec: 0).iso8601

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /between 9am and 5pm/)
      end

      it 'raises an error if bookings are not at top of the hour' do
        valid_params[:start_time] = (Time.zone.parse(valid_params[:start_time]) + 10.minutes).iso8601
        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::BadRequestError, /Bookings should always be made on the top of the hour, and multiples of 1 hour bookings allowes./)
      end
    end

    context 'when resource validations fail' do
      it 'raises an error if the resource is inactive' do
        resource.update!(is_active: false)

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::UnprocessableEntityError, /is not active/)
      end

      it 'raises a conflict error if there is an overlapping APPROVED booking' do
        # Create an already approved booking at the exact same time
        create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Approved")

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to raise_error(ApiErrors::ConflictError, /already booked/)
      end

      it 'ALLOWS creation if there is an overlapping PENDING booking' do
        # Create an overlapping booking that is only pending
        create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Pending")

        expect {
          service.create_booking(params: valid_params, current_user: user)
        }.to change(Booking, :count).by(1)
      end
    end
  end

  describe '#approve_or_reject_booking' do
    let(:admin_user) { create(:user, :admin) }
    let(:start_time) { 1.day.from_now.change(hour: 10, min: 0, sec: 0) }
    let(:end_time) { 1.day.from_now.change(hour: 11, min: 0, sec: 0) }

    let!(:target_booking) { create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Pending") }

    context 'when approving' do
      it 'successfully changes status to Approved' do
        service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Approved")
        expect(target_booking.reload.status).to eq("Approved")
      end

      it 'auto-rejects other pending bookings for the same time slot' do
        # Create two overlapping pending bookings
        overlapping1 = create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Pending")
        overlapping2 = create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Pending")

        # Create a completely unrelated booking (should not be touched)
        unrelated = create(:booking, resource: resource, start_time: start_time + 5.hours, end_time: end_time + 5.hours, status: "Pending")

        expect {
          service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Approved")
        }.to change(Booking, :count).by(-2) # The 2 overlapping ones are deleted!

        expect(target_booking.reload.status).to eq("Approved")
        expect(Booking.exists?(overlapping1.id)).to be false
        expect(Booking.exists?(overlapping2.id)).to be false
        expect(Booking.exists?(unrelated.id)).to be true

        # Verify they were moved to History
        history1 = History.find_by(original_booking_id: overlapping1.id)
        expect(history1.status).to eq("Rejected")
        expect(history1.rejection_reason).to match(/Auto-rejected/)
      end

      it 'raises a ConflictError if another approved booking already exists' do
        # Another admin already approved a different booking for this slot
        create(:booking, resource: resource, start_time: start_time, end_time: end_time, status: "Approved")

        expect {
          service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Approved")
        }.to raise_error(ApiErrors::ConflictError, /already has an approved booking/)
      end

      it 'raises error if status is not recognized' do
        expect {
          service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Invalid")
        }.to raise_error(ApiErrors::BadRequestError, /Invalid status update. Must be \'approved\' or \'rejected\'./)
      end
    end

    context 'when rejecting' do
      it 'raises an error if no rejection reason is provided' do
        expect {
          service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Rejected")
        }.to raise_error(ApiErrors::BadRequestError, /reason is required/)
      end

      it 'deletes the booking and moves it to History' do
        expect {
          service.approve_or_reject_booking(booking_id: target_booking.id, admin_user: admin_user, status: "Rejected", rejection_reason: "Room unavailable")
        }.to change(Booking, :count).by(-1)

        expect(Booking.exists?(target_booking.id)).to be false

        history = History.find_by(original_booking_id: target_booking.id)
        expect(history.status).to eq("Rejected")
        expect(history.rejection_reason).to eq("Room unavailable")
      end
    end
  end

  describe '#list_user_active_bookings' do
    it 'raises BadRequestError if an invalid status filter is passed' do
      expect {
        service.list_user_active_bookings(current_user: user, params: { status: "InvalidStatus" })
      }.to raise_error(ApiErrors::BadRequestError, /Invalid active booking status filter/)
    end

    it 'allows valid statuses like Pending and Approved' do
      expect { service.list_user_active_bookings(current_user: user, params: { status: "Pending" }) }.not_to raise_error
      expect { service.list_user_active_bookings(current_user: user, params: { status: "Approved" }) }.not_to raise_error
    end
  end

  describe '#list_user_history_bookings' do
    it 'raises BadRequestError if an invalid historical status filter is passed' do
      expect {
        service.list_user_history_bookings(current_user: user, params: { status: "Pending" }) # Pending is active, not history
      }.to raise_error(ApiErrors::BadRequestError, /Invalid historical booking status filter/)
    end

    it 'allows valid statuses like Cancelled or Utilized' do
      expect { service.list_user_history_bookings(current_user: user, params: { status: "Cancelled" }) }.not_to raise_error
      expect { service.list_user_history_bookings(current_user: user, params: { status: "Utilized" }) }.not_to raise_error
      expect { service.list_user_history_bookings(current_user: user, params: { status: "Rejected" }) }.not_to raise_error
      expect { service.list_user_history_bookings(current_user: user, params: { status: "Released" }) }.not_to raise_error
    end
  end

  describe '#list_all_active_bookings' do
    it 'raises BadRequestError if an invalid status filter is passed' do
      expect {
        service.list_all_active_bookings(params: { status: "InvalidStatus" })
      }.to raise_error(ApiErrors::BadRequestError, /Invalid active booking status filter/)
    end

    it 'allows valid statuses like Pending and Approved' do
      expect { service.list_all_active_bookings(params: { status: "Pending" }) }.not_to raise_error
      expect { service.list_all_active_bookings(params: { status: "Approved" }) }.not_to raise_error
    end
  end

  describe '#list_all_history_bookings' do
    it 'raises BadRequestError if an invalid historical status filter is passed' do
      expect {
        service.list_all_history_bookings(params: { status: "Pending" })
      }.to raise_error(ApiErrors::BadRequestError, /Invalid historical booking status filter/)
    end

    it 'allows valid statuses like Cancelled or Utilized' do
      expect { service.list_all_history_bookings(params: { status: "Cancelled" }) }.not_to raise_error
      expect { service.list_all_history_bookings(params: { status: "Utilized" }) }.not_to raise_error
      expect { service.list_all_history_bookings(params: { status: "Rejected" }) }.not_to raise_error
      expect { service.list_all_history_bookings(params: { status: "Released" }) }.not_to raise_error
    end
  end

  describe '#check_in' do
    let(:booking) { create(:booking, status: "Approved", start_time: Time.current + 5.minutes) }
    let(:admin_user) { create(:user, :admin) }

    it 'raises error if booking is not approved' do
      pending_booking = create(:booking, status: "Pending")
      expect {
        service.check_in(booking_id: pending_booking.id, admin_user: admin_user)
      }.to raise_error(ApiErrors::UnprocessableEntityError, /Only approved bookings can be checked in./)
    end

    it 'raises error if booking is not within 15 minutes of check-in' do
      expect {
        service.check_in(booking_id: booking.id, admin_user: admin_user)
      }.to raise_error(ApiErrors::BadRequestError, /You can only check in within 15 minutes of the scheduled start time./)
    end
  end

  describe '#auto_release_unutilized_bookings' do
    it 'releases unutilized bookings strictly past the 15-minute window' do
      # 1. Expired: Started 20 minutes ago
      expired_booking = create(:booking, status: "Approved", start_time: 20.minutes.ago)

      # 2. Valid: Started 5 minutes ago (still has 10 mins to check in)
      valid_booking = create(:booking, status: "Approved", start_time: 5.minutes.ago)

      expect {
        service.auto_release_unutilized_bookings
      }.to change(Booking, :count).by(-1)

      expect(Booking.exists?(expired_booking.id)).to be false
      expect(Booking.exists?(valid_booking.id)).to be true

      history = History.find_by(original_booking_id: expired_booking.id)
      expect(history.status).to eq("Released")
      expect(history.rejection_reason).to match(/Auto-released due to no-show/)
    end
  end
end
