require 'rails_helper'

RSpec.describe Resource, type: :model do
  describe 'associations' do
    it { should belong_to(:resource_type) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:location) }
    it { should validate_presence_of(:description) }

    describe 'uniqueness' do
      subject { create(:resource) }
      it { should validate_uniqueness_of(:name).scoped_to(:location) }
    end

    describe 'lengths' do
      it { should validate_length_of(:name).is_at_most(100) }
      it { should validate_length_of(:description).is_at_most(500) }
      it { should validate_length_of(:location).is_at_most(150) }
    end
  end
end
