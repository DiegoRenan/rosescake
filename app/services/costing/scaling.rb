module Costing
  # What a recipe or a product looks like at another final measure: "1 kg of
  # this recipe" scales every line by the same factor. Read only — nothing is
  # saved, the admin is only trying amounts out.
  #
  # A recipe scales from its declared yield, so the measure asked for has to be
  # of the same kind (g/kg, ml/l, porções...). A product has no yield: it
  # scales from the weight its composition adds up to (Product#yield_estimate).
  class Scaling
    class Error < Costing::Error; end

    # `original` is the line as registered (for a per-person component, already
    # times the headcount); `quantity` is the same line at the simulated measure,
    # in the line's own unit.
    Row = Data.define(:line, :component, :original, :quantity, :unit, :cost)

    attr_reader :factor, :base_quantity, :base_unit, :quantity, :unit, :rows, :ingredients

    def self.for_recipe(recipe, quantity:, unit:, price_book: PriceBook.new)
      quantity = parse(quantity)
      unless MeasurementUnit.compatible?(unit, recipe.yield_unit)
        raise Error, "#{recipe.name} rende em #{MeasurementUnit.name_for(recipe.yield_unit, 2)}: " \
                     "informe em #{compatible_names(recipe.yield_unit)}."
      end

      base = BigDecimal(recipe.yield_quantity.to_s)
      factor = factor_for(quantity, unit, base, recipe.yield_unit)
      explosion = Explosion.new(price_book)

      rows = recipe.items.includes(:component).map do |item|
        row(explosion, item, BigDecimal(item.quantity.to_s), factor)
      end
      lines = Explosion.for_recipe(recipe, batches: factor, price_book: price_book)

      new(factor:, base_quantity: base, base_unit: recipe.yield_unit, quantity:, unit:, rows:, lines:)
    end

    def self.for_product(product, quantity:, unit:, people_count: nil, price_book: PriceBook.new)
      quantity = parse(quantity)
      people_count = people_count.presence&.to_i
      if product.requires_people_count? && people_count.to_i <= 0
        raise MissingPeopleCountError, "#{product.name} tem itens calculados por pessoa: informe a quantidade de pessoas."
      end

      estimate = product.yield_estimate(people_count: people_count, price_book: price_book)
      raise Error, "A composição de #{product.name} não tem peso para escalar." if estimate.empty?
      unless MeasurementUnit.compatible?(unit, estimate.unit)
        raise Error, "#{product.name} é medido em #{estimate.liquid? ? "volume" : "peso"}: " \
                     "informe em #{compatible_names(estimate.unit)}."
      end

      factor = factor_for(quantity, unit, estimate.total, estimate.unit)
      explosion = Explosion.new(price_book)

      rows = product.components.includes(:component).map do |component|
        per = component.per_person? ? BigDecimal(people_count.to_s) : 1
        row(explosion, component, BigDecimal(component.quantity.to_s) * per, factor)
      end
      lines = Explosion.for_product(product, product_quantity: factor, people_count: people_count, price_book: price_book)

      new(factor:, base_quantity: estimate.total, base_unit: estimate.unit, quantity:, unit:, rows:, lines:)
    end

    def self.parse(input)
      quantity = QuantityInput.parse(input)
      raise Error, "Informe uma quantidade maior que zero, como 1 ou 1,5." unless quantity&.positive?

      quantity
    end

    def self.factor_for(quantity, unit, base, base_unit)
      (MeasurementUnit.convert(quantity, from: unit, to: base_unit) / base).round(RATE_SCALE, ROUNDING)
    end

    def self.compatible_names(code)
      MeasurementUnit.options_compatible_with(code).map(&:last).map { |unit| MeasurementUnit.name_for(unit, 2) }.to_sentence(two_words_connector: " ou ", last_word_connector: " ou ")
    end

    def self.row(explosion, line, original, factor)
      scaled = (original * factor).round(QUANTITY_SCALE, ROUNDING)
      cost = explosion.call(line.component, scaled, line.unit, measured_cooked: line.measured_cooked)
                      .sum(BigDecimal(0), &:cost)

      Row.new(line: line, component: line.component, original: original, quantity: scaled, unit: line.unit, cost: cost)
    end

    private_class_method :parse, :factor_for, :compatible_names, :row

    def initialize(factor:, base_quantity:, base_unit:, quantity:, unit:, rows:, lines:)
      @factor = factor
      @base_quantity = base_quantity
      @base_unit = base_unit
      @quantity = quantity
      @unit = unit
      @rows = rows
      @ingredients = ShoppingList.from_lines(lines)
    end

    def total_cost
      ingredients.sum(BigDecimal(0), &:cost)
    end
  end
end
