require "rails_helper"

RSpec.describe Costing::ShoppingList do
  describe ".for_order" do
    it "merges one ingredient reached through two different recipes into a single row" do
      sugar = create(:ingredient, name: "Açúcar", base_unit: "kg")
      create(:purchase, ingredient: sugar, quantity: 1, unit: "kg", amount_paid: "5.00")

      filling = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: filling, component: sugar, quantity: 2, unit: "kg")
      topping = create(:recipe, yield_quantity: 1, yield_unit: "porcao")
      create(:recipe_item, recipe: topping, component: sugar, quantity: 3, unit: "kg")

      product = create(:product)
      create(:product_component, product: product, component: filling, quantity: 1, unit: "porcao")
      create(:product_component, product: product, component: topping, quantity: 1, unit: "porcao")

      order = create(:order)
      create(:order_item, order: order, product: product, quantity: 1)

      rows = described_class.for_order(order)

      expect(rows.size).to eq(1)
      expect(rows.first.quantity).to eq(BigDecimal("5"))
      expect(rows.first.cost).to eq(BigDecimal("25"))
    end

    it "reports each ingredient in its own base unit" do
      milk = create(:ingredient, name: "Leite", base_unit: "l")
      create(:purchase, ingredient: milk, quantity: 10, unit: "l", amount_paid: "50.00")
      product = create(:product)
      create(:product_component, product: product, component: milk, quantity: 750, unit: "ml")
      order = create(:order)
      create(:order_item, order: order, product: product, quantity: 1)

      row = described_class.for_order(order).first

      expect(row.base_unit).to eq("l")
      expect(row.quantity).to eq(BigDecimal("0.75"))
    end

    it "includes the waste percentage, matching the quantity used for the cost" do
      tomato = create(:ingredient, name: "Tomate", base_unit: "kg", waste_percentage: 10)
      create(:purchase, ingredient: tomato, quantity: 1, unit: "kg", amount_paid: "10.00")
      product = create(:product)
      create(:product_component, product: product, component: tomato, quantity: 1, unit: "kg")
      order = create(:order)
      create(:order_item, order: order, product: product, quantity: 1)

      row = described_class.for_order(order).first

      expect(row.quantity).to eq(BigDecimal("1.1111"))
      expect(row.cost).to eq(BigDecimal("11.11"))
    end

    it "reads back from the snapshot once the order has been costed" do
      ingredient = create(:ingredient, name: "Farinha", base_unit: "kg")
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "8.00")
      product = create(:product)
      create(:product_component, product: product, component: ingredient, quantity: 2, unit: "kg")
      order = create(:order)
      create(:order_item, order: order, product: product, quantity: 1)

      Costing::OrderCost.call(order)
      # A later purchase must not move a list that belongs to a frozen calculation.
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg",
                        amount_paid: "80.00", purchased_on: Date.current)

      row = described_class.for_order(order.reload).first

      expect(row.quantity).to eq(BigDecimal("2"))
      expect(row.cost).to eq(BigDecimal("16"))
    end

    it "agrees with the quantities stored in the cost breakdown" do
      ingredient = create(:ingredient, base_unit: "kg", waste_percentage: 15)
      create(:purchase, ingredient: ingredient, quantity: 1, unit: "kg", amount_paid: "60.00")
      product = create(:product)
      create(:product_component, product: product, component: ingredient, quantity: 3, unit: "kg")
      order = create(:order)
      create(:order_item, order: order, product: product, quantity: 2)

      result = Costing::OrderCost.call(order)
      live_rows = described_class.from_lines(result.lines)
      stored_rows = described_class.from_breakdown(result.breakdown)

      expect(stored_rows.map(&:quantity)).to eq(live_rows.map(&:quantity))
      expect(stored_rows.map(&:cost)).to eq(live_rows.map(&:cost))
    end
  end
end
