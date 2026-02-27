require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    # Presence requirements
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:email) }
    it { should validate_presence_of(:employee_id) }
    it { should validate_presence_of(:role) }

    # Uniqueness (requires a subject to be created first for strict DB tests)
    describe 'uniqueness rules' do
      subject { create(:user) }
      it { should validate_uniqueness_of(:email).case_insensitive }
      it { should validate_uniqueness_of(:employee_id) }
    end

    # Length bounds
    it { should validate_length_of(:name).is_at_most(100) }
    it { should validate_length_of(:employee_id).is_at_most(50) }
    it { should validate_length_of(:email).is_at_most(255) }

    # Format bounds
    it { should allow_value("Ishaan Srivastava").for(:name) }
    it { should_not allow_value("Ishaan 123").for(:name).with_message("cannot contain numbers") }

    # Enum bounds
    it { should validate_inclusion_of(:role).in_array([ "ADMIN", "USER" ]) }
  end

  describe 'methods' do
    it 'knows if the user is an admin' do
      user = build(:user, role: "USER")
      admin = build(:user, role: "ADMIN")

      expect(user.admin?).to be false
      expect(admin.admin?).to be true
    end
  end
end
