module Costing
  # Per-run cache of ingredient unit costs, plus the warnings collected along the
  # way. One instance is threaded through an entire calculation so that a
  # sub-recipe shared by three products prices its ingredients only once.
  class PriceBook
    LAST_PURCHASE = "last_purchase".freeze
    AVERAGE_PURCHASE = "average_purchase".freeze

    attr_reader :costing_method, :average_count, :warnings

    def self.from_settings(settings = SiteSetting.instance)
      new(costing_method: settings.costing_method, average_count: settings.costing_average_count)
    end

    def initialize(costing_method: LAST_PURCHASE, average_count: 3)
      @costing_method = costing_method
      @average_count = average_count
      @cache = {}
      @warnings = []
    end

    # Cost of one `ingredient.base_unit`, or nil when the ingredient has never
    # been purchased. Deliberately nil and not zero: an unknown price has to
    # surface as a warning instead of quietly understating the total.
    def unit_cost(ingredient)
      return @cache[ingredient.id] if @cache.key?(ingredient.id)

      @cache[ingredient.id] = compute_unit_cost(ingredient)
    end

    def warn(code, **details)
      warning = { "code" => code.to_s }.merge(details.transform_keys(&:to_s))
      @warnings << warning unless @warnings.include?(warning)
      warning
    end

    private

    def compute_unit_cost(ingredient)
      prices = ingredient.purchases.recent.limit(sample_size).filter_map(&:unit_price)

      if prices.empty?
        warn(:missing_purchase, ingredient_id: ingredient.id, ingredient: ingredient.name)
        return nil
      end

      (prices.sum / prices.size).round(RATE_SCALE, ROUNDING)
    end

    def sample_size
      return 1 unless costing_method == AVERAGE_PURCHASE

      average_count.to_i.clamp(1, 100)
    end
  end
end
