require 'rails_helper'

RSpec.describe ResourceServices, type: :model do
  let(:service) { ResourceServices.new }
  let!(:resource_type) do
    create(:resource_type, type: "Projector", schema_definition: { "resolution" => "string", "brightness" => "number" })
  end
  let!(:resource) do
    create(:resource, resource_type: resource_type, name: "Proj-01", properties: { "resolution" => "1080p", "brightness" => 3000 })
  end
  let(:user) { create(:user) }

  describe '#create_resource' do
    it 'creates a resource successfully with valid properties' do
      params = {
        resource_type_id: resource_type.id,
        name: "Proj-02",
        description: "A shiny new 4K projector.",
        location: "Conference Room C",
        properties: { "resolution" => "4K", "brightness" => 5000 },
        is_active: true
      }

      expect {
        service.create_resource(params: params)
      }.to change(Resource, :count).by(1)
    end

    it 'raises BadRequestError if a required property is missing' do
      params = {
        resource_type_id: resource_type.id,
        name: "Proj-03",
        properties: { "resolution" => "4K" } # missing brightness
      }

      expect {
        service.create_resource(params: params)
      }.to raise_error(ApiErrors::BadRequestError, /is required in the ResourceType schema/)
    end

    it 'raises BadRequestError if an extra property is provided' do
      params = {
        resource_type_id: resource_type.id,
        name: "Proj-04",
        properties: { "resolution" => "4K", "brightness" => 5000, "color" => "black" }
      }

      expect {
        service.create_resource(params: params)
      }.to raise_error(ApiErrors::BadRequestError, /not defined in the ResourceType schema/)
    end

    it 'raises BadRequestError if property type is wrong' do
      params = {
        resource_type_id: resource_type.id,
        name: "Proj-05",
        properties: { "resolution" => "4K", "brightness" => "Very Bright" } # string instead of number
      }

      expect {
        service.create_resource(params: params)
      }.to raise_error(ApiErrors::BadRequestError, /must be a Number/)
    end

    it 'raises BadRequestError if resource_type_id is wrong' do
      params = {
        resource_type_id: 99999,
        name: "Proj-06",
        properties: { "resolution" => "4K", "brightness" => 5000 }
      }

      expect {
        service.create_resource(params: params)
      }.to raise_error(ActiveRecord::RecordNotFound, /Couldn't find ResourceType with 'id'=99999/)
    end

    it 'raises BadRequest if the properties are not a valid JSON object (Hash)' do
      params = {
        resource_type_id: resource_type.id,
        name: "Proj-07",
        properties: "not a hash"
      }

      expect {
        service.create_resource(params: params)
      }.to raise_error(ApiErrors::BadRequestError, /Properties must be a valid JSON object \(Hash\)/)
    end
  end

  describe '#get_all' do
    it 'raises BadRequestError if start_time is provided but end_time is missing' do
      expect {
        service.get_all(params: { start_time: Time.current })
      }.to raise_error(ApiErrors::BadRequestError, /must be provided together/)
    end

    it 'raises BadRequestError if end_time is provided but start_time is missing' do
      expect {
        service.get_all(params: { end_time: Time.current })
      }.to raise_error(ApiErrors::BadRequestError, /must be provided together/)
    end

    it 'raises BadRequestError if start_time is after end_time' do
      expect {
        service.get_all(params: { start_time: Time.current, end_time: 1.day.ago })
      }.to raise_error(ApiErrors::BadRequestError, /start_time must be before end_time/)
    end

    it 'does not raise an error if valid start_time and end_time are provided' do
      expect {
        service.get_all(params: { start_time: Time.current, end_time: 1.day.from_now })
      }.not_to raise_error
    end

    it 'does not raise an error if no times are provided at all' do
      expect { service.get_all(params: {}) }.not_to raise_error
    end
  end

  describe '#update_resource' do
    it 'updates the properties successfully' do
      params = { properties: { "resolution" => "4K", "brightness" => 4000 } }
      service.update_resource(resource_id: resource.id, params: params)

      expect(resource.reload.properties["resolution"]).to eq("4K")
      expect(resource.properties["brightness"]).to eq(4000)
    end

    it 'raises BadRequestError if resource_id is wrong' do
      params = { properties: { "resolution" => "4K", "brightness" => 4000 } }
      expect {
        service.update_resource(resource_id: 99999, params: params)
      }.to raise_error(ActiveRecord::RecordNotFound, /Couldn't find Resource with 'id'=99999/)
    end

    it 'raises BadRequestError if properties are invalid STRING' do
      params = { properties: { "resolution" => 1080, "brightness" => 3000 } }
      expect {
        service.update_resource(resource_id: resource.id, params: params)
      }.to raise_error(ApiErrors::BadRequestError, /must be a String/)
    end

    it 'raises BadRequestError if properties are invalid NUMBER' do
      params = { properties: { "resolution" => "4K", "brightness" => "Very Bright" } }
      expect {
        service.update_resource(resource_id: resource.id, params: params)
      }.to raise_error(ApiErrors::BadRequestError, /must be a Number/)
    end

    it 'raises BadRequestError if properties are missing' do
      params = { properties: {} }
      expect {
        service.update_resource(resource_id: resource.id, params: params)
      }.to raise_error(ApiErrors::BadRequestError, /is required in the ResourceType schema/)
    end

    it 'raises BadRequestError if properties are extra' do
      params = { properties: { "resolution" => "4K", "brightness" => 4000, "color" => "black" } }
      expect {
        service.update_resource(resource_id: resource.id, params: params)
      }.to raise_error(ApiErrors::BadRequestError, /not defined in the ResourceType schema/)
    end

    it 'raises BadRequestError if resource_type_id is wrong' do
      params = { resource_type_id: 99999 }
      expect {
        service.update_resource(resource_id: resource.id, params: params)
      }.to raise_error(ActiveRecord::RecordNotFound, /Couldn't find ResourceType with 'id'=99999/)
    end
  end

  describe '#delete_resource' do
    it 'deletes the resource and cleanly cascades cancellations to all active bookings' do
      # Create an approved booking
      approved_booking = create(
        :booking,
        resource: resource,
        user: user,
        start_time: 1.day.from_now.change(hour: 10, min: 0, sec: 0),
        end_time: 1.day.from_now.change(hour: 11, min: 0, sec: 0),
        status: "Approved"
      )

      # Create a pending booking
      pending_booking = create(
        :booking,
        resource: resource,
        user: user,
        start_time: 2.days.from_now.change(hour: 10, min: 0, sec: 0),
        end_time: 2.days.from_now.change(hour: 11, min: 0, sec: 0),
        status: "Pending"
      )

      # Delete the Resource!
      expect {
        service.delete_resource(resource_id: resource.id)
      }.to change(Resource, :count).by(-1).and change(Booking, :count).by(-2)

      # Verify the Resource is gone
      expect(Resource.exists?(resource.id)).to be false

      # Verify the Audits log the cancellations
      history_approved = History.find_by(original_booking_id: approved_booking.id)
      expect(history_approved).not_to be_nil
      expect(history_approved.status).to eq("Cancelled")
      expect(history_approved.rejection_reason).to eq("Resource no longer available due to unforeseen circumstances.")

      history_pending = History.find_by(original_booking_id: pending_booking.id)
      expect(history_pending).not_to be_nil
      expect(history_pending.status).to eq("Cancelled")
      expect(history_pending.rejection_reason).to eq("Resource no longer available due to unforeseen circumstances.")
    end

    it 'raises RecordNotFound if resource_id is wrong' do
      expect {
        service.delete_resource(resource_id: 99999)
      }.to raise_error(ActiveRecord::RecordNotFound, /Couldn't find Resource with 'id'=99999/)
    end
  end
end
