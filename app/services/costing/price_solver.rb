module Costing
  # Cost → selling price, under a margin or a markup, with the fees charged on
  # the selling price itself (taxes, card fees) solved for. Shared by an order's
  # quote (OrderCost) and a product's suggested price (ProductPrice), so the two
  # never disagree on the formula.
  class PriceSolver
    def initialize(mode:, value:, price_fee_rate:)
      @mode = mode
      @value = BigDecimal(value.to_s)
      @fee_rate = price_fee_rate
    end

    # Margin is profit as a share of the selling price, markup a multiplier on
    # the cost — they are not interchangeable. Price-based fees are solved for in
    # closed form rather than iterated, so two runs of the same data give
    # bit-identical results.
    def call(cost)
      raise InvalidPricingError, "As taxas sobre o preço somam 100% ou mais." if fee_rate >= 1

      case mode
      when "markup"
        raise InvalidPricingError, "O markup precisa ser maior que zero." unless value.positive?

        money(cost * value / (1 - fee_rate))
      else
        margin_rate = value / 100
        if margin_rate + fee_rate >= 1
          raise InvalidPricingError, "A margem somada às taxas sobre o preço chega a 100%: preço impossível."
        end

        money(cost / (1 - margin_rate - fee_rate))
      end
    end

    private

    attr_reader :mode, :value, :fee_rate

    def money(amount)
      amount.round(MONEY_SCALE, ROUNDING)
    end
  end
end
