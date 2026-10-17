FactoryBot.define do
  factory :address do
    user
    zip { "01310100" }
    street { "Avenida Paulista" }
    number { "1000" }
    neighborhood { "Bela Vista" }
    city { "São Paulo" }
    state { "SP" }
  end
end
