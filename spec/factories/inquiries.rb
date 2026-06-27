FactoryBot.define do
  factory :inquiry do
    name { Faker::Name.name }
    email { Faker::Internet.email }
    phone { Faker::PhoneNumber.cell_phone }
    message { Faker::Lorem.sentence }
    event_date { 2.weeks.from_now.to_date }
    status { "pending" }
  end
end
