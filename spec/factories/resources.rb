FactoryBot.define do
  factory :resource do
    sequence(:name) { |n| "Room #{n}" }
    sequence(:location) { |n| "Building A, Floor #{n}" }
    description { "A standard room" }
    is_active { true }
    properties { { "capacity" => 10, "has_tv" => "yes" } }

    association :resource_type
  end
end
