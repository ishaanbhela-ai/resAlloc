FactoryBot.define do
  factory :history do
    original_booking_id { rand(1..1000) } # bigint
    user_name { "John Doe" }
    # user_email and user_employee_id don't actually exist on this table!
    resource_name { "MacBook Pro" }
    start_time { 1.day.ago }
    end_time { 1.day.ago + 2.hours }
    purpose { "Project work" }
    status { "Cancelled" }
    user_id { SecureRandom.uuid }
    resource_id { rand(1..1000) } # bigint

    # Optional fields
    checked_in_at { nil }
    rejection_reason { "Owner cancelled" }
    details { {} }
  end
end
