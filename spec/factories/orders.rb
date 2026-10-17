FactoryBot.define do
  factory :order do
    association :user
    customer_name { Faker::Name.name }
    delivery_zip { "01310100" }
    delivery_street { "Avenida Paulista" }
    delivery_number { "1000" }
    delivery_neighborhood { "Bela Vista" }
    delivery_city { "São Paulo" }
    delivery_state { "SP" }
    status { "pending" }
    event_date { 1.week.from_now.to_date }
    message { Faker::Lorem.sentence }
    cart_summary { "2x Bolo de Chocolate (unidade) - R$99,80" }
    total { 99.80 }
  end
end
