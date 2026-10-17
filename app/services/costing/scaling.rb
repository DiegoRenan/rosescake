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
    # in the line's own unit. A line not written in g/kg/ml/l ("1 unidade" of a
    # sub-recipe, "2 xícaras") also carries what it weighs, as a YieldEstimate,
    # in `original_weight` and `weight`; nil when it is already a weight or
    # nothing in it is weighed.
    Row = Data.define(:line, :component, :original, :quantity, :unit, :cost, :original_weight, :weight)

    attr_reader :factor, :base_quantity, :base_unit, :quantity, :unit, :rows, :ingredients

    def self.for_recipe(recipe, quantity:, unit:, price_book: PriceBook.new)
      quantity = parse(quantity)
      base, base_unit = recipe_base(recipe, unit, price_book)
      factor = factor_for(quantity, unit, base, base_unit)
      explosion = Explosion.new(price_book)

      rows = recipe.items.includes(:component).map do |item|
        row(explosion, item, BigDecimal(item.quantity.to_s), factor)
      end
      lines = Explosion.for_recipe(recipe, batches: factor, price_book: price_book)

      new(factor:, base_quantity: base, base_unit: base_unit, quantity:, unit:, rows:, lines:)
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
                     "informe em #{unit_names(MeasurementUnit.options_compatible_with(estimate.unit))}."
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

    # The units a recipe can be simulated in: those of its yield and, for a
    # yield counted in units or portions, g/kg or ml/l from what its
    # ingredients weigh.
    def self.recipe_units(recipe, estimate)
      units = MeasurementUnit.options_compatible_with(recipe.yield_unit)
      return units unless weighable?(recipe, estimate)

      units + MeasurementUnit.options_compatible_with(estimate.unit)
    end

    def self.weighable?(recipe, estimate)
      !MeasurementUnit.fetch(recipe.yield_unit).dimension.in?(%i[mass volume]) && !estimate.empty?
    end

    # What the measure asked for is compared with: the declared yield, or, for
    # "1 unidade" asked for in kg, the weight of the whole batch.
    def self.recipe_base(recipe, unit, price_book)
      return [ BigDecimal(recipe.yield_quantity.to_s), recipe.yield_unit ] if MeasurementUnit.compatible?(unit, recipe.yield_unit)

      estimate = recipe.yield_estimate(price_book)
      return [ estimate.total, estimate.unit ] if weighable?(recipe, estimate) && MeasurementUnit.compatible?(unit, estimate.unit)

      raise Error, "#{recipe.name} rende em #{MeasurementUnit.name_for(recipe.yield_unit, 2)}: " \
                   "informe em #{unit_names(recipe_units(recipe, estimate))}."
    end

    # Typed text ("1,5", "1/2"), or an amount another simulation worked out.
    def self.parse(input)
      quantity = input.is_a?(Numeric) ? BigDecimal(input.to_s) : QuantityInput.parse(input)
      raise Error, "Informe uma quantidade maior que zero, como 1 ou 1,5." unless quantity&.positive?

      quantity
    end

    def self.factor_for(quantity, unit, base, base_unit)
      (MeasurementUnit.convert(quantity, from: unit, to: base_unit) / base).round(RATE_SCALE, ROUNDING)
    end

    def self.unit_names(options)
      options.map { |_label, code| MeasurementUnit.name_for(code, 2) }
             .to_sentence(two_words_connector: " ou ", last_word_connector: " ou ")
    end

    def self.row(explosion, line, original, factor)
      scaled = (original * factor).round(RATE_SCALE, ROUNDING)
      lines = explosion.call(line.component, scaled, line.unit, measured_cooked: line.measured_cooked)

      Row.new(line: line, component: line.component, original: original, quantity: scaled, unit: line.unit,
              cost: lines.sum(BigDecimal(0), &:cost),
              original_weight: weight_of(explosion, line, original), weight: weight_of(explosion, line, scaled, lines))
    end

    def self.weight_of(explosion, line, quantity, lines = nil)
      return if MeasurementUnit.exists?(line.unit) && MeasurementUnit.fetch(line.unit).dimension.in?(%i[mass volume])

      lines ||= explosion.call(line.component, quantity, line.unit, measured_cooked: line.measured_cooked)
      estimate = YieldEstimate.new(lines)
      estimate unless estimate.empty?
    end

    private_class_method :parse, :factor_for, :unit_names, :row, :weight_of, :recipe_base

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
