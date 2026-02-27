class ReleaseUnutilizedBookingsJob < ApplicationJob
  queue_as :default

  def perform(*args)
    BookingServices.new.auto_release_unutilized_bookings
  end
end
