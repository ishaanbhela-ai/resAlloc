FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    sequence(:employee_id) { |n| "EMP#{n}" }
    name { "Test User" }
    password { "password123" }
    role { "USER" }

    trait :admin do
      role { "ADMIN" }
      name { "Test Admin" }
      sequence(:email) { |n| "admin#{n}@example.com" }
    end
  end
end
