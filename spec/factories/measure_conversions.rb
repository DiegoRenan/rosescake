FactoryBot.define do
  # Without ingredient it is the default row of the measure; the trait makes it
  # the exception for one ingredient.
  factory :measure_conversion do
    measure { "colher_sopa" }
    quantity { 15 }
    unit { "ml" }

    trait :for_ingredient do
      association :ingredient, base_unit: "kg"
      quantity { 12 }
      unit { "g" }
    end
  end
end
