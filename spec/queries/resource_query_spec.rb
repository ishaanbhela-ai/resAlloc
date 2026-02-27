require 'rails_helper'

RSpec.describe ResourceQuery do
  let(:query) { ResourceQuery.new }
  let!(:resource_type_1) { create(:resource_type, type: "Projector") }
  let!(:resource_type_2) { create(:resource_type, type: "Room") }

  let!(:resource_a) { create(:resource, resource_type: resource_type_1, name: "Proj-A") }
  let!(:resource_b) { create(:resource, resource_type: resource_type_1, name: "Proj-B") }
  let!(:resource_c) { create(:resource, resource_type: resource_type_2, name: "Room-1") }

  describe '#all' do
    context 'when no filters are applied' do
      it 'returns all resources' do
        result = query.all
        expect(result.length).to eq(3)
        expect(result).to include(resource_a, resource_b, resource_c)
      end
    end

    context 'when filtered by resource_type_id' do
      it 'returns only resources belonging to that type' do
        result = query.all(resource_type_id: resource_type_1.id)
        expect(result.length).to eq(2)
        expect(result).to include(resource_a, resource_b)
        expect(result).not_to include(resource_c)
      end
    end

    context 'when filtered by availability (start_time and end_time)' do
      let(:target_start) { 1.day.from_now.change(hour: 10, min: 0, sec: 0) }
      let(:target_end) { 1.day.from_now.change(hour: 12, min: 0, sec: 0) }

      it 'returns all resources if there are NO bookings at all' do
        result = query.all(start_time: target_start, end_time: target_end)
        expect(result.length).to eq(3)
      end

      it 'returns all resources if bookings are only PENDING (not Approved)' do
        create(:booking, resource: resource_a, status: "Pending", start_time: target_start, end_time: target_end)

        result = query.all(start_time: target_start, end_time: target_end)
        expect(result.length).to eq(3)
      end

      it 'EXCLUDES resources that have an APPROVED overlapping booking' do
        # resource_a is strictly booked during our target window
        create(:booking, resource: resource_a, status: "Approved", start_time: target_start, end_time: target_end)

        result = query.all(start_time: target_start, end_time: target_end)
        expect(result.length).to eq(2)
        expect(result).to include(resource_b, resource_c)
        expect(result).not_to include(resource_a)
      end

      it 'INCLUDES resources whose APPROVED bookings are outside the target window' do
        # resource_a is booked for TOMORROW, our query is for THE DAY AFTER
        create(:booking, resource: resource_a, status: "Approved", start_time: target_start + 1.day, end_time: target_end + 1.day)

        result = query.all(start_time: target_start, end_time: target_end)
        expect(result.length).to eq(3)
        expect(result).to include(resource_a)
      end

      it 'EXCLUDES resources if the APPROVED booking overlaps even partially' do
        # Target: 10:00 to 12:00
        # Booking: 11:00 to 13:00 (Overlaps!)
        create(:booking, resource: resource_a, status: "Approved",
               start_time: target_start + 1.hour,
               end_time: target_end + 1.hour)

        result = query.all(start_time: target_start, end_time: target_end)
        expect(result).not_to include(resource_a)
      end
    end

    context 'when applying both filters simultaneously' do
      it 'chains type filter and availability filter' do
        target_start = 1.day.from_now.change(hour: 10, min: 0, sec: 0)
        target_end = 1.day.from_now.change(hour: 12, min: 0, sec: 0)

        # Book resource_a (Projector) so it's unavailable
        create(:booking, resource: resource_a, status: "Approved", start_time: target_start, end_time: target_end)

        # Query specifically for Projectors that are available
        result = query.all(resource_type_id: resource_type_1.id, start_time: target_start, end_time: target_end)

        # Only resource_b is a Projector AND available
        expect(result.length).to eq(1)
        expect(result).to include(resource_b)
      end
    end
  end
end
