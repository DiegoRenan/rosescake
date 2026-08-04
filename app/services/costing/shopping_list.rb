module Costing
  # Aggregates the very same explosion the cost uses, grouped by ingredient.
  # Walking the graph a second time is exactly how a shopping list ends up
  # disagreeing with the cost it was supposed to match.
  class ShoppingList
    Row = Data.define(:ingredient_id, :name, :base_unit, :quantity, :cost)

    # Once an order has a stored snapshot, the list is read back from it so the
    # quantities always match the cost the admin actually approved.
    def self.for_order(order, price_book: nil)
      return from_breakdown(order.cost_breakdown) if order.cost_calculated?

      from_lines(Explosion.for_order(order, price_book: price_book || PriceBook.from_settings))
    end

    def self.from_lines(lines)
      lines.group_by(&:ingredient_id).map do |ingredient_id, group|
        first = group.first

        Row.new(
          ingredient_id: ingredient_id,
          name: first.ingredient_name,
          base_unit: first.base_unit,
          quantity: group.sum(BigDecimal(0), &:gross_quantity).round(QUANTITY_SCALE, ROUNDING),
          cost: group.sum(BigDecimal(0), &:cost)
        )
      end.sort_by(&:name)
    end

    def self.from_breakdown(breakdown)
      Array(breakdown["ingredients"]).map do |row|
        Row.new(
          ingredient_id: row["ingredient_id"],
          name: row["name"],
          base_unit: row["unit"],
          quantity: BigDecimal(row["quantity"].to_s),
          cost: BigDecimal(row["cost"].to_s)
        )
      end.sort_by(&:name)
    end
  end
end
