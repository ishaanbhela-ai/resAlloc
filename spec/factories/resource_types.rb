FactoryBot.define do
  factory :resource_type do
    sequence(:type) { |n| "Room Type #{n}" }
    schema_definition { { "capacity" => "number", "has_tv" => "string" } }
  end
end
