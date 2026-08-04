FactoryBot.define do
  factory :indirect_cost do
    sequence(:name) { |n| "Custo indireto #{n}" }
    kind { "per_order" }
    value { "30.00" }
    active { true }
    position { 0 }

    trait :per_person do
      kind { "per_person" }
      value { "5.00" }
    end

    trait :percentage_of_cost do
      kind { "percentage_of_cost" }
      value { "10.00" }
    end

    trait :percentage_of_price do
      kind { "percentage_of_price" }
      value { "5.00" }
    end
  end
end
