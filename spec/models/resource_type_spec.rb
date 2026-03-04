require 'rails_helper'

RSpec.describe ResourceType, type: :model do
  describe 'associations' do
    it { should have_many(:resources) }
  end

  describe 'validations' do
    it { should validate_presence_of(:type) }

    describe 'uniqueness rules' do
      subject { create(:resource_type) }
      it { should validate_uniqueness_of(:type) }
    end
  end

  describe 'schema_definition validation' do
    let(:resource_type) { build(:resource_type) }

    it 'is valid with a proper hash schema mapping to string and number' do
      resource_type.schema_definition = { "color" => "string", "size" => "number" }
      expect(resource_type).to be_valid
    end

    it 'is invalid if the schema is not a hash (e.g. an array)' do
      resource_type.schema_definition = [ "color", "size" ]
      expect(resource_type).to be_invalid
      expect(resource_type.errors[:schema_definition]).to include("must be a valid JSON object")
    end

    it 'is invalid if the schema has more than 10 properties' do
      large_schema = {}
      11.times { |i| large_schema["prop_#{i}"] = "string" }
      resource_type.schema_definition = large_schema

      expect(resource_type).to be_invalid
      expect(resource_type.errors[:schema_definition]).to include("can have a maximum of 10 properties")
    end

    it 'is invalid if a property type is not string or number' do
      resource_type.schema_definition = { "is_active" => "boolean" }
      expect(resource_type).to be_invalid
      expect(resource_type.errors[:schema_definition].first).to include("invalid type 'boolean'")
    end

    it 'is valid if schema_definition is completely empty (optional)' do
      resource_type.schema_definition = {}
      expect(resource_type).to be_valid
    end
  end
end
