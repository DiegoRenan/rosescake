FactoryBot.define do
  factory :order_item do
    association :order
    association :product
    product_name { "Bolo de Chocolate" }
    unit { "unidade" }
    unit_price { "49.90" }
    quantity { 1 }
    position { 0 }
  end
end
