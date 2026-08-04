FactoryBot.define do
  factory :recipe do
    sequence(:name) { |n| "Receita #{n}" }
    category { "Acompanhamentos" }
    yield_quantity { 10 }
    yield_unit { "porcao" }
    prep_time_minutes { 45 }
    active { true }
  end
end
