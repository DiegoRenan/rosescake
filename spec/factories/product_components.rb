FactoryBot.define do
  # The polymorphic component cannot be inferred, so every use picks a trait.
  factory :product_component do
    association :product
    quantity { 1 }
    unit { "kg" }
    basis { "fixed" }
    measured_cooked { false }
    position { 0 }

    trait :for_ingredient do
      component { association :ingredient, base_unit: "kg" }
    end

    trait :for_recipe do
      unit { "porcao" }
      component { association :recipe, yield_unit: "porcao" }
    end

    trait :per_person do
      basis { "per_person" }
    end

    for_ingredient
  end
end
