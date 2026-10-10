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

  describe "for a product sold by weight" do
    # 2,5 kg of ingredients for R$ 60,00: R$ 24,00 per kg.
    let(:cake) do
      flour = create(:ingredient, base_unit: "kg").tap do |ingredient|
        create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "24.00")
      end
      create(:product, sold_by: "weight", weight_min: 1, weight_max: 3, weight_step: "0.5").tap do |product|
        create(:product_component, product: product, component: flour, quantity: "2.5", unit: "kg")
      end
    end

    it "prices per kg, dividing by the composition weight" do
      result = described_class.call(cake, settings: settings("margin", "40"))

      expect(result.ingredient_cost).to eq(BigDecimal("24.00"))
      expect(result.suggested_price).to eq(BigDecimal("40.00"))
    end

    it "refuses when the composition has no weight to divide by" do
      product = create(:product, sold_by: "weight", weight_min: 1, weight_max: 3, weight_step: "0.5")
      create(:product_component, product: product, component: create(:ingredient, base_unit: "unidade"),
                                 quantity: 1, unit: "unidade")

      expect { described_class.call(product, settings: settings("margin", "40")) }
        .to raise_error(Costing::InvalidPricingError, /por kg/)
    end
  end
end
