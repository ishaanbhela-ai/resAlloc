require 'rails_helper'

RSpec.describe Booking, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:resource) }
  end

  describe 'validations' do
    it { should validate_presence_of(:start_time) }
    it { should validate_presence_of(:end_time) }
    it { should validate_presence_of(:purpose) }

    it { should validate_inclusion_of(:status).in_array([ "Pending", "Approved" ]) }
    it { should validate_length_of(:purpose).is_at_most(500) }
  end
end
