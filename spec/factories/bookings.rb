FactoryBot.define do
  factory :booking do
    purpose { "Standard meeting" }
    status { "Pending" }

    # By default, a valid 1-hour booking starting at 10 AM tomorrow
    start_time { 1.day.from_now.change(hour: 10, min: 0, sec: 0) }
    end_time { 1.day.from_now.change(hour: 11, min: 0, sec: 0) }

    association :user
    association :resource
  end
end
