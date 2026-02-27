module Api
  module V1
    class BookingsController < ApplicationController
      before_action :authenticate_user!
      before_action :authorize_admin!, only: [ :admin_active, :admin_history, :update_status, :checkin ]
      before_action :authorize_user!, only: [ :create, :cancel ]

      def create
        booking = BookingServices.new.create_booking(params: create_booking_params, current_user: current_user)

        render json: format_booking(booking), status: :created
      end

      def active
        bookings_relation = BookingServices.new.list_user_active_bookings(current_user: current_user, params: user_booking_filter_params)
        @pagy, @bookings = pagy(bookings_relation)

        render json: {
          data: @bookings.map { |b| format_booking(b) },
          meta: {
            page: @pagy.page,
            limit: @pagy.limit,
            total: @pagy.count,
            total_pages: @pagy.pages
          }
        }, status: :ok
      end

      def history
        bookings_relation = BookingServices.new.list_user_history_bookings(current_user: current_user, params: user_booking_filter_params)
        @pagy, @bookings = pagy(bookings_relation)

        render json: {
          data: @bookings.map { |b| format_history_booking(b) },
          meta: {
            page: @pagy.page,
            limit: @pagy.limit,
            total: @pagy.count,
            total_pages: @pagy.pages
          }
        }, status: :ok
      end

      def cancel
        BookingServices.new.cancel_booking(booking_id: params[:id], current_user: current_user)
        render json: { message: "Booking cancelled successfully" }, status: :ok
      end

      # Admin Actions

      def admin_active
        bookings_relation = BookingServices.new.list_all_active_bookings(params: admin_booking_filter_params)
        @pagy, @bookings = pagy(bookings_relation)

        render json: {
          data: @bookings.map { |b| format_booking(b) },
          meta: {
            page: @pagy.page,
            limit: @pagy.limit,
            total: @pagy.count,
            total_pages: @pagy.pages
          }
        }, status: :ok
      end

      def admin_history
        bookings_relation = BookingServices.new.list_all_history_bookings(params: admin_booking_filter_params)
        @pagy, @bookings = pagy(bookings_relation)

        render json: {
          data: @bookings.map { |b| format_history_booking(b) },
          meta: {
            page: @pagy.page,
            limit: @pagy.limit,
            total: @pagy.count,
            total_pages: @pagy.pages
          }
        }, status: :ok
      end

      def update_status
        BookingServices.new.approve_or_reject_booking(
          booking_id: params[:id],
          admin_user: current_user,
          status: params[:status],
          rejection_reason: params[:rejection_reason]
        )

        render json: { message: "Booking status updated successfully" }, status: :ok
      end

      def checkin
        BookingServices.new.check_in(booking_id: params[:id], admin_user: current_user)

        render json: {
          status: "utilized",
          message: "Booking checked in successfully"
        }, status: :ok
      end

      private

      def format_booking(booking)
        {
          id: booking.id,
          resource_name: booking.resource.name,
          user_name: booking.user.name,
          start_time: booking.start_time,
          end_time: booking.end_time,
          purpose: booking.purpose,
          status: booking.status
        }
      end

      def format_history_booking(audit)
        {
          id: audit.original_booking_id,
          resource_name: audit.resource_name,
          user_name: audit.user_name,
          start_time: audit.start_time,
          end_time: audit.end_time,
          purpose: audit.purpose,
          status: audit.status,
          checked_in_at: audit.checked_in_at,
          rejection_reason: audit.rejection_reason
        }
      end

      def create_booking_params
        params.require(:resource_id)
        params.require(:start_time)
        params.require(:end_time)

        params.permit(:resource_id, :start_time, :end_time, :purpose)
      end

      def user_booking_filter_params
        params.permit(:resource_id, :status)
      end

      def admin_booking_filter_params
        params.permit(:user_id, :resource_id, :status)
      end
    end
  end
end
