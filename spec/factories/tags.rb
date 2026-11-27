FactoryBot.define do
  factory :tag do
    sequence(:name) { |n| "Ocasião #{n}" }
  end
end
