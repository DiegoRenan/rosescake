FactoryBot.define do
  factory :ingredient do
    sequence(:name) { |n| "Ingrediente #{n}" }
    category { association :ingredient_category }
    base_unit { "kg" }
    waste_percentage { 0 }
    cooking_factor { 1.0 }
    active { true }

    trait :with_waste do
      waste_percentage { 10 }
    end

    trait :cooked_loss do
      cooking_factor { 0.75 }
    end

    trait :liquid do
      base_unit { "l" }
    end

    trait :discrete do
      base_unit { "unidade" }
    end
  end
end
