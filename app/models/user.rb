class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtBlacklist
  ROLE = %w[ADMIN USER].freeze

  validates :name, :email, :encrypted_password, :role, :employee_id, presence: true
  validates :role, inclusion: { in: ROLE }
  validates :email, :employee_id, uniqueness: true

  # Domain Validations
  validates :name, length: { maximum: 100 }, format: { without: /\d/, message: "cannot contain numbers" }
  validates :employee_id, length: { maximum: 50 }
  validates :email, length: { maximum: 255 }

  def admin?
    role == "ADMIN"
  end
end
