FactoryBot.define do
  factory :recipe_category do
    sequence(:name) { |n| "Categoria de receita #{n}" }
  end
end
