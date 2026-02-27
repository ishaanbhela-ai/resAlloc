require 'rails_helper'

RSpec.describe UserServices, type: :model do
  let(:service) { UserServices.new }
  let!(:user) { create(:user, password: "old_password123") }

  describe '#update_password' do
    context 'when all validations pass' do
      it 'successfully updates the password' do
        params = {
          old_password: "old_password123",
          new_password: "new_password_123",
          new_password_confirmation: "new_password_123"
        }

        service.update_password(current_user: user, params: params)

        # Verify that Devise detects the new password
        expect(user.reload.valid_password?("new_password_123")).to be true
      end
    end

    context 'when validations fail' do
      it 'raises BadRequestError if new password and confirmation do not match' do
        params = {
          old_password: "old_password123",
          new_password: "new_password_123",
          new_password_confirmation: "different_password"
        }

        expect {
          service.update_password(current_user: user, params: params)
        }.to raise_error(ApiErrors::BadRequestError, /do not match/)
      end

      it 'raises UnauthorizedError if old password is incorrect' do
        params = {
          old_password: "wrong_password",
          new_password: "new_password_123",
          new_password_confirmation: "new_password_123"
        }

        expect {
          service.update_password(current_user: user, params: params)
        }.to raise_error(ApiErrors::UnauthorizedError, /Incorrect old password/)
      end

      it 'raises BadRequestError if new password is too short' do
        params = {
          old_password: "old_password123",
          new_password: "short",
          new_password_confirmation: "short"
        }

        expect {
          service.update_password(current_user: user, params: params)
        }.to raise_error(ApiErrors::BadRequestError, /at least 6 characters/)
      end
    end
  end

  describe '#create_user' do
    it 'creates a new user via UserQuery' do
      params = {
        email: "new_employee@example.com",
        name: "New Employee",
        employee_id: "EMP1000",
        password: "password123",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to change(User, :count).by(1)

      expect(User.find_by(email: "new_employee@example.com")).not_to be_nil
    end

    it 'raises BadRequestError if email is already taken' do
      params = {
        email: user.email,
        name: "New Employee",
        employee_id: "EMP1000",
        password: "password123",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Email has already been taken/)
    end

    it 'raises RecordInvalid if employee_id is already taken' do
      params = {
        email: "new_employee@example.com",
        name: "New Employee",
        employee_id: user.employee_id,
        password: "password123",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Employee has already been taken/)
    end

    it 'raises RecordInvalid if required fields are missing' do
      params = {
        email: "incomplete@example.com",
        name: "", # Missing name
        employee_id: "EMP1001",
        password: "password123",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Name can't be blank/)
    end

    it 'raises RecordInvalid if input fields are exceptionally long' do
      params = {
        email: "long_email@example.com",
        name: "A" * 105, # Max is 100
        employee_id: "EMP1002",
        password: "password123",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Name is too long/)
    end
    it 'raises BadRequestError if password is too short' do
      params = {
        email: "new_employee@example.com",
        name: "New Employee",
        employee_id: "EMP1000",
        password: "short",
        role: "USER"
      }

      expect {
        service.create_user(params: params)
      }.to raise_error(ActiveRecord::RecordInvalid, /Password is too short/)
    end
  end

  describe '#delete_user' do
    it 'deletes the specified user' do
      user_to_delete = create(:user)

      expect {
        service.delete_user(user_id: user_to_delete.id)
      }.to change(User, :count).by(-1)

      expect(User.exists?(user_to_delete.id)).to be false
    end
  end

  describe '#get_all' do
    it 'returns all users' do
      users = service.get_all
      expect(users).to include(user)
    end
  end

  describe '#current_user' do
    it 'returns the user by ID' do
      found_user = service.current_user(user_id: user.id)
      expect(found_user).to eq(user)
    end
  end
end
