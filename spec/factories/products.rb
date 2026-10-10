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

    # Bolo por kg: R$ 106,70/kg, de 1 a 4 kg de 0,5 em 0,5.
    trait :by_weight do
      sold_by { "weight" }
      price { "106.70" }
      weight_min { 1 }
      weight_max { 4 }
      weight_step { "0.5" }
    end
  end
end
