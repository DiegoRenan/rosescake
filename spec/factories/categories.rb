FactoryBot.define do
  factory :category do
    sequence(:name) { |n| "Bolos #{n}" }
    description { Faker::Lorem.sentence }
    position { 0 }
    # slug is auto-generated from name by the model's before_validation
  end
end
