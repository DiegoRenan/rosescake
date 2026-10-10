module Costing
  # The single walker over the composition graph. Everything that needs to know
  # what a recipe, a product or an order consumes goes through here, so the cost
  # and the shopping list can never drift apart.
  class Explosion
    MAX_DEPTH = 10

    IngredientLine = Data.define(:ingredient_id, :ingredient_name, :base_unit,
                                 :net_quantity, :gross_quantity, :unit_cost,
                                 :cost, :path, :order_item_id) do
      def initialize(order_item_id: nil, **rest)
        super
      end

      def priced?
        !unit_cost.nil?
      end
    end

    attr_reader :price_book

    # `batches: 1` means "one full yield of this recipe".
    def self.for_recipe(recipe, batches: 1, price_book: PriceBook.new)
      wanted = BigDecimal(recipe.yield_quantity.to_s) * BigDecimal(batches.to_s)
      new(price_book).call(recipe, wanted, recipe.yield_unit)
    end

    def self.for_product(product, product_quantity: 1, people_count: nil, price_book: PriceBook.new)
      new(price_book).product_lines(product, product_quantity, people_count)
    end

    # Every ingredient the order consumes, tagged with the line it came from.
    # Order items whose product was deleted contribute nothing and raise a
    # warning instead of silently costing zero.
    def self.for_order(order, price_book: PriceBook.new)
      explosion = new(price_book)

      order.items.includes(product: { components: :component }).flat_map do |item|
        if item.product.nil?
          price_book.warn(:product_removed, order_item_id: item.id, product: item.product_name)
          next []
        end

        if item.product.components.empty?
          price_book.warn(:product_not_composed, order_item_id: item.id, product: item.product_name)
          next []
        end

        quantity = explosion.order_item_quantity(item)
        next [] if quantity.nil?

        explosion
          .product_lines(item.product, quantity, order.people_count)
          .map { |line| line.with(order_item_id: item.id) }
      end
    end

    # How many times the product's composition the line stands for. By the
    # unit, its quantity. By weight, the composition is one cake of known
    # weight: two cakes of 1,5 kg from a 2,5 kg composition are 2 × 1,5 / 2,5.
    # Nil, with a warning, when the composition has no weight to scale by.
    def order_item_quantity(item)
      return BigDecimal(item.quantity.to_s) unless item.by_weight?

      kg = item.product.composition_weight_kg(price_book)
      if kg.nil?
        price_book.warn(:product_without_weight, order_item_id: item.id, product: item.product_name)
        return nil
      end

      (BigDecimal(item.quantity.to_s) * BigDecimal(item.weight.to_s) / kg).round(RATE_SCALE, ROUNDING)
    end

    # `conversions` is loaded on the first household measure met, so a tree
    # written only in g/ml never queries it.
    def initialize(price_book = PriceBook.new, conversions: nil)
      @price_book = price_book
      @conversions = conversions
    end

    def product_lines(product, product_quantity = 1, people_count = nil)
      path = [ product.name ]

      product.components.includes(:component).flat_map do |component|
        call(component.component,
             BigDecimal(component.quantity.to_s) * product_multiplier(component, product_quantity, people_count),
             component.unit,
             measured_cooked: component.measured_cooked,
             path: path)
      end
    end

    def call(component, quantity, unit, measured_cooked: false, stack: [], path: [])
      case component
      when Ingredient then [ ingredient_line(component, quantity, unit, measured_cooked, path) ]
      when Recipe then recipe_lines(component, quantity, unit, stack, path)
      else []
      end
    end

    private

    # "fixed" is per unit of the product sold; "per_person" also multiplies by
    # the headcount. Both scale with how many of the product the order asks for.
    def product_multiplier(component, product_quantity, people_count)
      quantity = BigDecimal(product_quantity.to_s)
      return quantity unless component.per_person?

      if people_count.blank? || people_count.to_i <= 0
        raise MissingPeopleCountError,
              "#{component.component_name} é calculado por pessoa: informe a quantidade de pessoas."
      end

      quantity * BigDecimal(people_count.to_s)
    end

    def ingredient_line(ingredient, quantity, unit, measured_cooked, path)
      if KitchenMeasure.exists?(unit)
        quantity, unit = conversions.resolve(quantity, measure: unit, ingredient: ingredient)
      end

      net = MeasurementUnit.convert(quantity, from: unit, to: ingredient.base_unit)

      # Cooking factor first, and only when the quantity was written as the
      # finished weight ("300 g de carne assada"): walk back to the raw weight.
      # Waste second — that is what actually has to be bought.
      raw = measured_cooked ? net / BigDecimal(ingredient.cooking_factor.to_s) : net
      gross = (raw * ingredient.waste_multiplier).round(QUANTITY_SCALE, ROUNDING)

      unit_cost = price_book.unit_cost(ingredient)
      cost = unit_cost.nil? ? BigDecimal(0) : (gross * unit_cost).round(MONEY_SCALE, ROUNDING)

      IngredientLine.new(
        ingredient_id: ingredient.id,
        ingredient_name: ingredient.name,
        base_unit: ingredient.base_unit,
        net_quantity: net.round(QUANTITY_SCALE, ROUNDING),
        gross_quantity: gross,
        unit_cost: unit_cost,
        cost: cost,
        path: path
      )
    end

    def conversions
      @conversions ||= MeasureConversion::Table.load
    end

    def recipe_lines(recipe, quantity, unit, stack, path)
      raise CircularRecipeError, "receita circular detectada em #{recipe.name}" if stack.include?(recipe.id)
      raise DepthExceededError, "composição muito profunda em #{recipe.name}" if stack.size >= MAX_DEPTH

      wanted = MeasurementUnit.convert(quantity, from: unit, to: recipe.yield_unit)
      # Fractional on purpose and never rounded up: you buy ingredients, not
      # whole batches. 47 people against a 10-portion recipe is 4.7 batches.
      batches = (wanted / BigDecimal(recipe.yield_quantity.to_s)).round(RATE_SCALE, ROUNDING)

      next_stack = stack + [ recipe.id ]
      next_path = path + [ recipe.name ]

      recipe.items.includes(:component).flat_map do |item|
        call(item.component,
             BigDecimal(item.quantity.to_s) * batches,
             item.unit,
             measured_cooked: item.measured_cooked,
             stack: next_stack,
             path: next_path)
      end
    end
  end
end
