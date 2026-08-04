FactoryBot.define do
  factory :purchase do
    association :ingredient
    quantity { 10 }
    unit { "kg" }
    amount_paid { "100.00" }
    supplier { "Mercado Central" }
    purchased_on { Date.current }
  end
end
