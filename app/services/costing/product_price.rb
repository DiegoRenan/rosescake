module Costing
  # A product's suggested selling price, from its composition: ingredient cost,
  # plus the indirect costs that are a percentage (of cost or of price), under
  # the default margin/markup from SiteSetting.
  #
  # Per-order and per-person indirect costs (gas, transport, packaging per
  # guest) are left out on purpose: they belong to an order, not to one unit of
  # a product, and OrderCost adds them when the order is quoted.
  class ProductPrice
    Result = Data.define(:ingredient_cost, :suggested_price, :pricing_mode, :pricing_value)

    def self.call(product, people_count: nil, price_book: PriceBook.new, settings: SiteSetting.instance)
      new(product, people_count:, price_book:, settings:).call
    end

    def initialize(product, people_count:, price_book:, settings:)
      @product = product
      @people_count = people_count
      @price_book = price_book
      @settings = settings
    end

    def call
      ingredient_cost = product.estimated_cost(people_count: people_count, price_book: price_book)
      ingredient_cost = per_kg(ingredient_cost) if product.by_weight?
      of_cost_amount = (ingredient_cost * rate(costs.percentage_of_cost)).round(MONEY_SCALE, ROUNDING)

      suggested_price = PriceSolver.new(mode: settings.default_pricing_mode,
                                        value: settings.default_pricing_value,
                                        price_fee_rate: rate(costs.percentage_of_price))
                                   .call(ingredient_cost + of_cost_amount)

      Result.new(ingredient_cost:, suggested_price:,
                 pricing_mode: settings.default_pricing_mode,
                 pricing_value: settings.default_pricing_value)
    end

    private

    attr_reader :product, :people_count, :price_book, :settings

    # A product sold by weight keeps `price` per kg, so its suggestion is too:
    # the composition is one cake, and its weight says how many kg that is.
    def per_kg(cost)
      kg = product.composition_weight_kg(price_book)
      unless kg
        raise InvalidPricingError,
              "#{product.name} é vendido por kg, mas nada na composição tem peso para calcular o custo por kg."
      end

      (cost / kg).round(MONEY_SCALE, ROUNDING)
    end

    def costs
      @costs ||= IndirectCost.active
    end

    def rate(scope)
      BigDecimal(scope.sum(:value).to_s) / 100
    end
  end
end
