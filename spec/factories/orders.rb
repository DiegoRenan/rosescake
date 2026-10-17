FactoryBot.define do
  factory :order do
    association :user
    customer_name { Faker::Name.name }
    delivery_address { "Rua das Flores, 123 — Centro, São Paulo" }
    status { "pending" }
    event_date { 1.week.from_now.to_date }
    message { Faker::Lorem.sentence }
    cart_summary { "2x Bolo de Chocolate (unidade) - R$99,80" }
    total { 99.80 }
  end
end
