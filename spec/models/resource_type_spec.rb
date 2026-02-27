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
end
