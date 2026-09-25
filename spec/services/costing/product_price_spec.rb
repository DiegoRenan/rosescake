require "rails_helper"

RSpec.describe Costing::ProductPrice do
  # One cake = R$ 60,00 of ingredients.
  let(:product) do
    flour = create(:ingredient, base_unit: "kg").tap do |ingredient|
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "60.00")
    end
    create(:product).tap do |product|
      create(:product_component, product: product, component: flour, quantity: 1, unit: "kg", basis: "fixed")
    end
  end

  def settings(mode, value)
    SiteSetting.instance.tap { |s| s.update!(default_pricing_mode: mode, default_pricing_value: value) }
  end

  it "applies the default margin to the ingredient cost" do
    result = described_class.call(product, settings: settings("margin", "40"))

    expect(result.ingredient_cost).to eq(BigDecimal("60.00"))
    expect(result.suggested_price).to eq(BigDecimal("100.00"))
  end

  it "applies a markup as a multiplier" do
    result = described_class.call(product, settings: settings("markup", "2.5"))

    expect(result.suggested_price).to eq(BigDecimal("150.00"))
  end

  it "adds percentage costs and solves for fees on the price, but not per-order costs" do
    create(:indirect_cost, :percentage_of_cost, value: "10")   # 60 → 66
    create(:indirect_cost, :percentage_of_price, value: "5")   # 66 / (1 - 0,40 - 0,05)
    create(:indirect_cost, kind: "per_order", value: "30")     # ignored: belongs to the order

    result = described_class.call(product, settings: settings("margin", "40"))

    expect(result.suggested_price).to eq(BigDecimal("120.00"))
  end
end
