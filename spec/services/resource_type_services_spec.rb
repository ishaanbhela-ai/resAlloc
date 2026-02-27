require 'rails_helper'

RSpec.describe ResourceTypeService, type: :model do
  let(:service) { ResourceTypeService.new }
  let!(:resource_type) { create(:resource_type, type: "Projector", schema_definition: { "resolution": "string" }) }

  describe '#create_resource_type' do
    it 'creates a new resource type' do
      params = {
        type: "Laptop",
        schema_definition: {
          "brand" => "string",
          "ram_size_gb" => "number"
        }
      }

      expect {
        service.create_resource_type(params: params)
      }.to change(ResourceType, :count).by(1)

      expect(ResourceType.last.type).to eq("Laptop")
    end

    it 'raises RecordInvalid if type name is missing' do
      params = {
        schema_definition: {
          "brand" => "string",
          "ram_size_gb" => "number"
        }
      }

      expect {
        service.create_resource_type(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Type can't be blank/)
    end

    it 'raises RecordInvalid if type name is not unique' do
      params = {
        type: "Projector", # Already exists from let!
        schema_definition: {
          "brightness" => "number"
        }
      }

      expect {
        service.create_resource_type(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Type has already been taken/)
    end
  end

  describe '#get_all' do
    it 'returns all resource types' do
      types = service.get_all
      expect(types.length).to eq(1)
      expect(types.first.type).to eq("Projector")
    end
  end

  describe '#get_resource_type' do
    it 'returns the resource type by ID' do
      found_type = service.get_resource_type(resource_type_id: resource_type.id)
      expect(found_type).to eq(resource_type)
    end

    it 'raises RecordNotFound if ID does not exist' do
      expect {
        service.get_resource_type(resource_type_id: 999999)
      }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  describe '#delete_resource_type' do
    it 'deletes the resource type if there are no associated resources' do
      expect {
        service.delete_resource_type(resource_type_id: resource_type.id)
      }.to change(ResourceType, :count).by(-1)

      expect(ResourceType.exists?(resource_type.id)).to be false
    end

    it 'raises ConflictError if the resource type still has active resources' do
      # Create a resource attached to this type
      create(:resource, resource_type: resource_type)

      expect {
        service.delete_resource_type(resource_type_id: resource_type.id)
      }.to raise_error(ApiErrors::ConflictError, /Cannot delete a resource type that still has resources assigned to it/)

      # Verify it was NOT deleted
      expect(ResourceType.exists?(resource_type.id)).to be true
    end
  end
end
