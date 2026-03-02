class BookingServices
  def create_booking(params:, current_user:)
    resource = ResourceQuery.new.find(params[:resource_id])

    start_time = Time.zone.parse(params[:start_time].to_s) rescue nil
    end_time = Time.zone.parse(params[:end_time].to_s) rescue nil

    if start_time.nil? || end_time.nil?
      raise ApiErrors::BadRequestError.new("Invalid time format.")
    end

    if BookingQuery.new.conflicting_bookings(resource_id: params[:resource_id], start_time: start_time, end_time: end_time) > 0
      raise ApiErrors::ConflictError.new("Resource is already booked at this time.")
    end

    if resource.is_active == false
      raise ApiErrors::UnprocessableEntityError.new("Resource is not active and cannot be booked.")
    end

    if start_time < Time.current
      raise ApiErrors::BadRequestError.new("Start time cannot be in the past.")
    end

    if end_time < start_time
      raise ApiErrors::BadRequestError.new("End time cannot be before start time.")
    end

    # Bookings should always be made on the top of the hour, and multiples of 1 hour bookings allowes
    if start_time.min != 0 || end_time.min != 0
      raise ApiErrors::BadRequestError.new("Bookings should always be made on the top of the hour, and multiples of 1 hour bookings allowes.")
    end

    if (end_time - start_time) % 1.hour != 0
      raise ApiErrors::BadRequestError.new("Bookings should always be made on the top of the hour, and multiples of 1 hour bookings allowes.")
    end

    # Only 9am to 5pm bookings allowed
    if start_time.hour < 9 || end_time.hour > 17
      raise ApiErrors::BadRequestError.new("Bookings should always be made between 9am and 5pm.")
    end

    booking_params = params.merge(
      user_id: current_user.id,
      start_time: start_time,
      end_time: end_time,
      status: "Pending"
    )

    BookingQuery.new.create_booking(booking_params)
  end

  def list_user_active_bookings(current_user:, params:)
    status = params[:status]
    if status.present? && ![ "Pending", "Approved" ].include?(status)
      raise ApiErrors::BadRequestError.new("Invalid active booking status filter.")
    end

    BookingQuery.new.list_user_active_bookings(
      current_user.id,
      resource_id: params[:resource_id],
      status: status
    )
  end

  def list_user_history_bookings(current_user:, params:)
    status = params[:status]
    if status.present? && ![ "Cancelled", "Rejected", "Utilized", "Released" ].include?(status)
      raise ApiErrors::BadRequestError.new("Invalid historical booking status filter.")
    end

    BookingQuery.new.list_user_history_bookings(
      current_user.id,
      resource_id: params[:resource_id],
      status: status
    )
  end

  def list_all_active_bookings(params:)
    status = params[:status]
    if status.present? && ![ "Pending", "Approved" ].include?(status)
      raise ApiErrors::BadRequestError.new("Invalid active booking status filter.")
    end

    BookingQuery.new.list_all_active_bookings(
      user_id: params[:user_id],
      resource_id: params[:resource_id],
      status: status
    )
  end

  def list_all_history_bookings(params:)
    status = params[:status]
    if status.present? && ![ "Cancelled", "Rejected", "Utilized", "Released" ].include?(status)
      raise ApiErrors::BadRequestError.new("Invalid historical booking status filter.")
    end

    BookingQuery.new.list_all_history_bookings(
      user_id: params[:user_id],
      resource_id: params[:resource_id],
      status: status
    )
  end

  def cancel_booking(booking_id:, current_user:)
    booking = BookingQuery.new.find_booking(booking_id)

    if booking.user_id != current_user.id && current_user.admin? == false
      raise ApiErrors::UnauthorizedError.new("You can only cancel your own bookings.")
    end

    archive_to_history(booking, "Cancelled")
    BookingQuery.new.delete_booking(booking)
  end

  def approve_or_reject_booking(booking_id:, admin_user:, status:, rejection_reason: nil)
    booking = BookingQuery.new.find_booking(booking_id)

    if status.downcase == "approved"
      # First, verify no other approved booking already conflicts
      if BookingQuery.new.conflicting_bookings(resource_id: booking.resource_id, start_time: booking.start_time, end_time: booking.end_time) > 0
        raise ApiErrors::ConflictError.new("Resource already has an approved booking for this time.")
      end

      BookingQuery.new.approve_booking(booking, admin_user.id, Time.current)

      # Auto-reject any other pending bookings that overlap
      overlapping_pending = BookingQuery.new.get_overlapping_pending_bookings(
        resource_id: booking.resource_id,
        start_time: booking.start_time,
        end_time: booking.end_time,
        exclude_booking_id: booking.id
      )

      overlapping_pending.each do |overlapping_booking|
        archive_to_history(overlapping_booking, "Rejected", rejection_reason: "Auto-rejected because another booking was approved for this time slot.")
        BookingQuery.new.delete_booking(overlapping_booking)
      end

    elsif status.downcase == "rejected"
      if rejection_reason.nil? || rejection_reason.empty?
        raise ApiErrors::BadRequestError.new("Rejection reason is required.")
      end
      archive_to_history(booking, "Rejected", rejection_reason: rejection_reason)
      BookingQuery.new.delete_booking(booking)

    else
      raise ApiErrors::BadRequestError.new("Invalid status update. Must be 'approved' or 'rejected'.")
    end
  end

  def check_in(booking_id:, admin_user:)
    booking = BookingQuery.new.find_booking(booking_id)

    if booking.status != "Approved"
      raise ApiErrors::UnprocessableEntityError.new("Only approved bookings can be checked in.")
    end

    if Time.current < booking.start_time || Time.current > booking.start_time + 15.minutes
      raise ApiErrors::BadRequestError.new("You can only check in within 15 minutes of the scheduled start time.")
    end

    archive_to_history(booking, "Utilized", checked_in_at: Time.current)
    BookingQuery.new.delete_booking(booking)
  end

  def auto_release_unutilized_bookings
    # Find bookings that were approved but the 15-minute check-in window has passed
    expired_bookings = BookingQuery.new.get_expired_approved_bookings(current_time: Time.current)

    expired_bookings.each do |booking|
      archive_to_history(booking, "Released", rejection_reason: "Auto-released due to no-show within 15 minutes of start time.")
      BookingQuery.new.delete_booking(booking)
    end
  end

  def cancel_active_bookings_for_resource(resource_id:, reason:)
    active_bookings = BookingQuery.new.get_active_bookings_for_resource(resource_id: resource_id)

    active_bookings.each do |booking|
      archive_to_history(booking, "Cancelled", rejection_reason: reason)
      BookingQuery.new.delete_booking(booking)
    end
  end

  private

  def archive_to_history(booking, terminal_status, rejection_reason: nil, checked_in_at: nil)
    # Fetch original references to denormalize names
    user = UserQuery.new.find(booking.user_id) rescue nil
    resource = ResourceQuery.new.find(booking.resource_id) rescue nil

    audit_params = {
      original_booking_id: booking.id,
      user_id: booking.user_id,
      user_name: user&.name || "Unknown User",
      resource_id: booking.resource_id,
      resource_name: resource&.name || "Unknown Resource",
      start_time: booking.start_time,
      end_time: booking.end_time,
      purpose: booking.purpose,
      status: terminal_status,
      rejection_reason: rejection_reason,
      checked_in_at: checked_in_at
    }

    BookingQuery.new.create_history(audit_params)
  end
end
