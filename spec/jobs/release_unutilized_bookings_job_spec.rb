require 'rails_helper'

RSpec.describe ReleaseUnutilizedBookingsJob, type: :job do
  describe '#perform' do
    it 'calls auto_release_unutilized_bookings on BookingServices' do
      # We don't want to test the entire BookingServices logic here (we already did that).
      # We just want to ensure the Job correctly calls the Service layer exactly once.

      service_mock = instance_double(BookingServices)
      expect(BookingServices).to receive(:new).and_return(service_mock)
      expect(service_mock).to receive(:auto_release_unutilized_bookings).once

      described_class.new.perform
    end

    it 'enqueues the job in the default queue' do
      expect {
        described_class.perform_later
      }.to have_enqueued_job(described_class).on_queue("default")
    end
  end
end
