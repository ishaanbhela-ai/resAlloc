class Booking < ApplicationRecord
  belongs_to :resource
  belongs_to :user

  validates :start_time, :end_time, :user_id, :resource_id, :purpose, presence: true
  validates :status, inclusion: { in: %w[Pending Approved] }

  # Domain Validations
  validates :purpose, length: { maximum: 500 }
end
