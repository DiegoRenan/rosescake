FactoryBot.define do
  factory :recipe do
    sequence(:name) { |n| "Receita #{n}" }
    category { association :recipe_category }
    yield_quantity { 10 }
    yield_unit { "porcao" }
    prep_time_minutes { 45 }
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
