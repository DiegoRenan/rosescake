module Costing
  # Turns an order into a cost and a suggested price, and freezes the result on
  # the order so that tomorrow's meat price does not silently rewrite yesterday's
  # numbers. Recalculating is always an explicit admin action.
  class OrderCost
    BREAKDOWN_VERSION = 1

    Result = Data.define(:ingredient_cost, :indirect_cost_total, :total_cost,
                         :suggested_price, :lines, :warnings, :breakdown)

    def self.call(order, price_book: nil)
      new(order, price_book: price_book).call
    end

    def initialize(order, price_book: nil)
      @order = order
      @price_book = price_book || PriceBook.from_settings
    end

    def call
      lines = Explosion.for_order(order, price_book: price_book)
      # Sum of already-rounded line costs, so the breakdown table the admin reads
      # adds up to the total shown.
      ingredient_cost = lines.sum(BigDecimal(0), &:cost)

      per_order_amount = money(active_costs.per_order.sum(:value))
      per_person_amount = money(per_person_rate * people_count)
      base_cost = ingredient_cost + per_order_amount + per_person_amount

      # Percentages of cost never compound with each other, so the result does
      # not depend on the order the costs were entered in.
      of_cost_amount = money(base_cost * percentage_of_cost_rate)
      cost_before_price_fees = base_cost + of_cost_amount

      suggested_price = solve_price(cost_before_price_fees)
      price_fee_amount = money(suggested_price * percentage_of_price_rate)

      indirect_cost_total = per_order_amount + per_person_amount + of_cost_amount + price_fee_amount
      total_cost = cost_before_price_fees + price_fee_amount

      breakdown = build_breakdown(lines, ingredient_cost, indirect_cost_total, total_cost,
                                  suggested_price, per_order_amount, per_person_amount,
                                  of_cost_amount, price_fee_amount)

      order.update!(
        ingredient_cost:     ingredient_cost,
        indirect_cost_total: indirect_cost_total,
        total_cost:          total_cost,
        suggested_price:     suggested_price,
        cost_breakdown:      breakdown,
        cost_calculated_at:  Time.current
      )

      Result.new(ingredient_cost:, indirect_cost_total:, total_cost:, suggested_price:,
                 lines:, warnings: price_book.warnings, breakdown:)
    end

    private

    attr_reader :order, :price_book

    # Margin is profit as a share of the selling price, markup a multiplier on
    # the cost — they are not interchangeable. Price-based fees (taxes, card
    # fees) are solved for in closed form rather than iterated, so two runs of
    # the same data give bit-identical results.
    def solve_price(cost)
      fee_rate = percentage_of_price_rate
      raise InvalidPricingError, "As taxas sobre o preço somam 100% ou mais." if fee_rate >= 1

      case order.pricing_mode
      when "markup"
        markup = decimal(order.pricing_value)
        raise InvalidPricingError, "O markup precisa ser maior que zero." unless markup.positive?

        money(cost * markup / (1 - fee_rate))
      else
        margin_rate = decimal(order.pricing_value) / 100
        if margin_rate + fee_rate >= 1
          raise InvalidPricingError, "A margem somada às taxas sobre o preço chega a 100%: preço impossível."
        end

        money(cost / (1 - margin_rate - fee_rate))
      end
    end

    def active_costs
      @active_costs ||= IndirectCost.active
    end

    def per_person_rate
      @per_person_rate ||= decimal(active_costs.per_person.sum(:value))
    end

    def percentage_of_cost_rate
      @percentage_of_cost_rate ||= decimal(active_costs.percentage_of_cost.sum(:value)) / 100
    end

    def percentage_of_price_rate
      @percentage_of_price_rate ||= decimal(active_costs.percentage_of_price.sum(:value)) / 100
    end

    def people_count
      count = order.people_count.to_i

      if count.zero? && per_person_rate.positive?
        price_book.warn(:missing_people_count)
      end

      BigDecimal(count)
    end

    def decimal(value)
      BigDecimal(value.to_s)
    end

    def money(value)
      value.round(MONEY_SCALE, ROUNDING)
    end

    # Every number goes in as a String: jsonb stores JSON numbers, and reading
    # one back gives a Float — BigDecimal("720.10") would return as 720.1.
    def build_breakdown(lines, ingredient_cost, indirect_cost_total, total_cost, suggested_price,
                        per_order_amount, per_person_amount, of_cost_amount, price_fee_amount)
      {
        "version" => BREAKDOWN_VERSION,
        "calculated_at" => Time.current.iso8601,
        "people_count" => order.people_count,
        "costing_method" => price_book.costing_method,
        "pricing" => { "mode" => order.pricing_mode, "value" => decimal(order.pricing_value).to_s("F") },
        "items" => breakdown_items(lines),
        "ingredients" => breakdown_ingredients(lines),
        "indirect" => breakdown_indirect(per_order_amount, per_person_amount,
                                         of_cost_amount, price_fee_amount),
        "totals" => {
          "ingredients" => ingredient_cost.to_s("F"),
          "indirect" => indirect_cost_total.to_s("F"),
          "total_cost" => total_cost.to_s("F"),
          "suggested_price" => suggested_price.to_s("F")
        },
        "warnings" => price_book.warnings
      }
    end

    def breakdown_items(lines)
      costs_by_item = lines.group_by(&:order_item_id).transform_values { |ls| ls.sum(BigDecimal(0), &:cost) }

      order.items.map do |item|
        {
          "order_item_id" => item.id,
          "product_name" => item.product_name,
          "quantity" => item.quantity,
          "per_person" => item.product&.requires_people_count? || false,
          "cost" => (costs_by_item[item.id] || BigDecimal(0)).to_s("F")
        }
      end
    end

    def breakdown_ingredients(lines)
      ShoppingList.from_lines(lines).map do |row|
        {
          "ingredient_id" => row.ingredient_id,
          "name" => row.name,
          "unit" => row.base_unit,
          "quantity" => row.quantity.to_s("F"),
          "cost" => row.cost.to_s("F")
        }
      end
    end

    def breakdown_indirect(per_order_amount, per_person_amount, of_cost_amount, price_fee_amount)
      [
        { "kind" => "per_order", "amount" => per_order_amount.to_s("F") },
        { "kind" => "per_person", "amount" => per_person_amount.to_s("F") },
        { "kind" => "percentage_of_cost", "amount" => of_cost_amount.to_s("F") },
        { "kind" => "percentage_of_price", "amount" => price_fee_amount.to_s("F") }
      ]
    end
  end
end
