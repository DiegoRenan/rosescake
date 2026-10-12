FactoryBot.define do
  factory :ingredient_category do
    sequence(:name) { |n| "Categoria #{n}" }
  end
end
