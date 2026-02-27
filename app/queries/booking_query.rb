class BookingQuery
  def create_booking(params)
    Booking.create!(params)
  end

  def find_booking(booking_id)
    Booking.find(booking_id)
  end

  def list_user_active_bookings(user_id, resource_id: nil, status: nil)
    bookings = Booking.where(user_id: user_id)
    bookings = bookings.where(resource_id: resource_id) if resource_id.present?
    bookings = bookings.where(status: status) if status.present?
    bookings.order(start_time: :asc)
  end

  def list_user_history_bookings(user_id, resource_id: nil, status: nil)
    bookings = Audit.where(user_id: user_id)
    bookings = bookings.where(resource_id: resource_id) if resource_id.present?
    bookings = bookings.where(status: status) if status.present?
    bookings.order(start_time: :desc)
  end

  def list_all_active_bookings(user_id: nil, resource_id: nil, status: nil)
    bookings = Booking.all
    bookings = bookings.where(user_id: user_id) if user_id.present?
    bookings = bookings.where(resource_id: resource_id) if resource_id.present?
    bookings = bookings.where(status: status) if status.present?
    bookings.order(start_time: :asc)
  end

  def list_all_history_bookings(user_id: nil, resource_id: nil, status: nil)
    bookings = Audit.all
    bookings = bookings.where(user_id: user_id) if user_id.present?
    bookings = bookings.where(resource_id: resource_id) if resource_id.present?
    bookings = bookings.where(status: status) if status.present?
    bookings.order(start_time: :desc)
  end

  def update_booking_status(booking, status)
    booking.update!(status: status)
  end

  def approve_booking(booking, admin_id, time)
    booking.update!(status: "Approved", approved_by: admin_id, approved_at: time)
  end

  def delete_booking(booking)
    booking.destroy!
  end

  def create_audit(audit_params)
    Audit.create!(audit_params)
  end

  def conflicting_bookings(resource_id:, start_time:, end_time:)
    Booking.where(resource_id: resource_id)
           .where("start_time < ? AND end_time > ?", end_time, start_time)
           .where(status: "Approved").count
  end

  def get_overlapping_pending_bookings(resource_id:, start_time:, end_time:, exclude_booking_id:)
    Booking.where(resource_id: resource_id)
           .where("start_time < ? AND end_time > ?", end_time, start_time)
           .where(status: "Pending")
           .where.not(id: exclude_booking_id)
  end

  def get_expired_approved_bookings(current_time:)
    Booking.where(status: "Approved")
           .where("start_time <= ?", current_time - 15.minutes)
  end

  def get_active_bookings_for_resource(resource_id:)
    Booking.where(resource_id: resource_id)
           .where(status: [ "Pending", "Approved" ])
  end
end
