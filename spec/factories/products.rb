FactoryBot.define do
  factory :product do
    association :category
    sequence(:name) { |n| "Bolo de Chocolate #{n}" }
    description { Faker::Lorem.paragraph }
    price { 49.90 }
    min_quantity { 1 }
    unit { "unidade" }
    position { 0 }
    active { true }
    status { "complete" }

    trait :incomplete do
      status { "incomplete" }
    end

    trait :review do
      status { "review" }
    end
  end
end
