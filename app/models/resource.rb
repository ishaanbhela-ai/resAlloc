class Resource < ApplicationRecord
  belongs_to :resource_type

  validates :name, :location, :description, presence: true
  validates :name, uniqueness: { scope: :location }

  # Domain Validations
  validates :name, length: { maximum: 100 }
  validates :description, length: { maximum: 500 }
  validates :location, length: { maximum: 150 }
end
