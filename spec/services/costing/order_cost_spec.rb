require "rails_helper"

RSpec.describe Costing::OrderCost do
  # A product whose ingredient cost is exactly R$ 100,00 for one unit, so the
  # pricing arithmetic below is easy to verify by hand.
  def order_costing(amount = "100.00", people_count: nil, **order_attrs)
    ingredient = create(:ingredient, base_unit: "kg")
    create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: amount)
    product = create(:product)
    create(:product_component, product: product, component: ingredient, quantity: 1, unit: "kg")

    order = create(:order, people_count: people_count, **order_attrs)
    create(:order_item, order: order, product: product, quantity: 1)
    order
  end

  describe "ingredient cost" do
    it "sums the exploded lines" do
      order = order_costing("100.00")

      result = described_class.call(order)

      expect(result.ingredient_cost).to eq(BigDecimal("100"))
    end

    it "matches the sum of the breakdown lines" do
      order = order_costing("100.00")

      result = described_class.call(order)
      lines_total = result.breakdown["ingredients"].sum(BigDecimal(0)) { |row| BigDecimal(row["cost"]) }

      expect(lines_total).to eq(result.ingredient_cost)
    end
  end

  describe "margin" do
    it "treats the margin as a share of the selling price" do
      order = order_costing("100.00", pricing_mode: "margin", pricing_value: "40")

      result = described_class.call(order)

      # 100 / (1 - 0.40)
      expect(result.suggested_price).to eq(BigDecimal("166.67"))
      expect(result.total_cost).to eq(BigDecimal("100"))
    end

    it "refuses a margin that makes the price unreachable" do
      order = order_costing("100.00", pricing_mode: "margin", pricing_value: "100")

      expect { described_class.call(order) }.to raise_error(Costing::InvalidPricingError)
    end
  end

  describe "markup" do
    it "multiplies the cost" do
      order = order_costing("100.00", pricing_mode: "markup", pricing_value: "2.8")

      result = described_class.call(order)

      expect(result.suggested_price).to eq(BigDecimal("280"))
    end
  end

  describe "indirect costs" do
    it "adds a fixed amount once per order" do
      create(:indirect_cost, kind: "per_order", value: "30.00")
      order = order_costing("100.00")

      result = described_class.call(order)

      expect(result.total_cost).to eq(BigDecimal("130"))
      expect(result.indirect_cost_total).to eq(BigDecimal("30"))
    end

    it "multiplies a per-person amount by the headcount" do
      create(:indirect_cost, :per_person, value: "5.00")
      order = order_costing("100.00", people_count: 50)

      result = described_class.call(order)

      expect(result.total_cost).to eq(BigDecimal("350"))
    end

    it "warns when a per-person cost meets a missing headcount" do
      create(:indirect_cost, :per_person, value: "5.00")
      order = order_costing("100.00", people_count: nil)

      result = described_class.call(order)

      expect(result.warnings).to include(hash_including("code" => "missing_people_count"))
      expect(result.total_cost).to eq(BigDecimal("100"))
    end

    it "applies a percentage of cost to ingredients plus fixed costs" do
      create(:indirect_cost, kind: "per_order", value: "20.00")
      create(:indirect_cost, :percentage_of_cost, value: "10.00")
      order = order_costing("100.00")

      result = described_class.call(order)

      # (100 + 20) * 1.10
      expect(result.total_cost).to eq(BigDecimal("132"))
    end

    it "does not compound two percentages of cost with each other" do
      create(:indirect_cost, :percentage_of_cost, name: "A", value: "10.00")
      create(:indirect_cost, :percentage_of_cost, name: "B", value: "10.00")
      order = order_costing("100.00")

      result = described_class.call(order)

      # 100 * 1.20, not 100 * 1.10 * 1.10
      expect(result.total_cost).to eq(BigDecimal("120"))
    end

    it "ignores inactive costs" do
      create(:indirect_cost, kind: "per_order", value: "30.00", active: false)
      order = order_costing("100.00")

      expect(described_class.call(order).total_cost).to eq(BigDecimal("100"))
    end
  end

  describe "percentage of the selling price" do
    it "solves for a price that still delivers the requested margin" do
      create(:indirect_cost, :percentage_of_price, value: "5.00")
      order = order_costing("100.00", pricing_mode: "margin", pricing_value: "40")

      result = described_class.call(order)

      # 100 / (1 - 0.40 - 0.05)
      expect(result.suggested_price).to eq(BigDecimal("181.82"))
      expect(result.total_cost).to eq(BigDecimal("109.09"))

      realized_margin = (result.suggested_price - result.total_cost) / result.suggested_price * 100
      expect(realized_margin.round(1)).to eq(BigDecimal("40.0"))
    end

    it "preserves the markup on the pre-fee cost" do
      create(:indirect_cost, :percentage_of_price, value: "5.00")
      order = order_costing("100.00", pricing_mode: "markup", pricing_value: "2.8")

      result = described_class.call(order)

      # 280 / 0.95
      expect(result.suggested_price).to eq(BigDecimal("294.74"))
    end

    it "refuses fees that reach 100% of the price" do
      create(:indirect_cost, :percentage_of_price, value: "100.00")
      order = order_costing("100.00")

      expect { described_class.call(order) }.to raise_error(Costing::InvalidPricingError)
    end
  end

  describe "the stored snapshot" do
    it "freezes the numbers on the order" do
      order = order_costing("100.00")

      described_class.call(order)
      order.reload

      expect(order).to be_cost_calculated
      expect(order.ingredient_cost).to eq(BigDecimal("100"))
      expect(order.total_cost).to eq(BigDecimal("100"))
      expect(order.suggested_price).to be_present
    end

    it "keeps the old numbers when a price changes until it is recalculated" do
      order = order_costing("100.00")
      described_class.call(order)

      ingredient = Ingredient.sole
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg",
                        amount_paid: "500.00", purchased_on: Date.current)

      expect(order.reload.total_cost).to eq(BigDecimal("100"))

      described_class.call(order)
      expect(order.reload.total_cost).to eq(BigDecimal("500"))
    end

    it "stores every number as a String so jsonb cannot turn it into a Float" do
      order = order_costing("720.10")

      breakdown = described_class.call(order).breakdown
      stored = Order.find(order.id).cost_breakdown

      expect(stored["totals"].values).to all(be_a(String))
      expect(stored["ingredients"].map { |row| row["cost"] }).to all(be_a(String))
      expect(BigDecimal(stored["totals"]["ingredients"])).to eq(BigDecimal("720.1"))
      expect(breakdown["pricing"]["value"]).to be_a(String)
    end

    it "produces identical results on two consecutive runs" do
      order = order_costing("123.45", people_count: 37, pricing_mode: "margin", pricing_value: "37.5")
      create(:indirect_cost, kind: "per_order", value: "17.30")
      create(:indirect_cost, :per_person, value: "3.70")
      create(:indirect_cost, :percentage_of_cost, value: "7.50")
      create(:indirect_cost, :percentage_of_price, value: "6.25")

      first = described_class.call(order)
      second = described_class.call(order.reload)

      expect(second.total_cost).to eq(first.total_cost)
      expect(second.suggested_price).to eq(first.suggested_price)
      expect(second.breakdown.except("calculated_at")).to eq(first.breakdown.except("calculated_at"))
    end
  end

  describe "a cake sold by weight" do
    # A 2,5 kg composition costing R$ 100,00 of ingredients.
    let(:cake) do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "40.00")
      create(:product, :by_weight).tap do |product|
        create(:product_component, product: product, component: ingredient, quantity: "2.5", unit: "kg")
      end
    end

    it "scales the composition by the weight ordered" do
      order = create(:order)
      create(:order_item, order: order, product: cake, quantity: 2, unit: "kg", weight: "1.5")

      result = described_class.call(order)

      # 2 cakes × 1,5 kg = 3 kg of a R$ 40/kg composition.
      expect(result.ingredient_cost).to eq(BigDecimal("120.00"))
      expect(result.breakdown["items"].sole).to include("weight" => "1.5")
    end

    it "warns instead of guessing when the composition has no weight" do
      product = create(:product, :by_weight)
      create(:product_component, product: product, component: create(:ingredient, base_unit: "unidade"),
                                 quantity: 1, unit: "unidade")
      order = create(:order)
      create(:order_item, order: order, product: product, unit: "kg", weight: "1.5")

      result = described_class.call(order)

      expect(result.ingredient_cost).to eq(BigDecimal("0"))
      expect(result.warnings).to include(hash_including("code" => "product_without_weight"))
    end
  end

  describe "problem cases" do
    it "warns and contributes nothing for a deleted product" do
      order = order_costing("100.00")
      Product.sole.destroy

      result = described_class.call(order.reload)

      expect(result.ingredient_cost).to eq(BigDecimal("0"))
      expect(result.warnings).to include(hash_including("code" => "product_removed"))
    end

    it "warns for a product with no composition" do
      order = create(:order)
      create(:order_item, order: order, product: create(:product))

      result = described_class.call(order)

      expect(result.warnings).to include(hash_including("code" => "product_not_composed"))
    end

    it "warns for an ingredient that was never purchased" do
      ingredient = create(:ingredient, name: "Sal", base_unit: "kg")
      product = create(:product)
      create(:product_component, product: product, component: ingredient, quantity: 1, unit: "kg")
      order = create(:order)
      create(:order_item, order: order, product: product)

      result = described_class.call(order)

      expect(result.warnings).to include(hash_including("code" => "missing_purchase"))
      expect(result.ingredient_cost).to eq(BigDecimal("0"))
    end

    it "raises when a per-person component has no headcount" do
      ingredient = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "10.00")
      product = create(:product)
      create(:product_component, :per_person, product: product, component: ingredient,
                                              quantity: 100, unit: "g")
      order = create(:order, people_count: nil)
      create(:order_item, order: order, product: product)

      expect { described_class.call(order) }.to raise_error(Costing::MissingPeopleCountError)
    end
  end
end
