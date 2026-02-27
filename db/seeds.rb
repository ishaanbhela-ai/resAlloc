# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
puts "Seeding admin user..."

admin = User.create!(
  name: "System Admin",
  employee_id: "ADMIN001",
  role: "ADMIN",
  email: "admin@example.com",
  password: "Admin@123",
  password_confirmation: "Admin@123"
)

puts "Admin created: #{admin.email}"
