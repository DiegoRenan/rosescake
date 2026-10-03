class MeasureConversion
  # Every conversion loaded once, so walking a recipe tree does not query the
  # table per item. Resolution order: the ingredient's exception, the default
  # row, then the registry default (only reached while a default row is missing).
  class Table
    def self.load
      new(MeasureConversion.all.to_a)
    end

    def initialize(rows)
      @defaults = rows.select(&:default?).index_by(&:measure)
      @exceptions = rows.reject(&:default?).index_by { |row| [ row.measure, row.ingredient_id ] }
    end

    # [quantity, unit] that one `measure` stands for, for this ingredient.
    def conversion_for(measure, ingredient)
      row = @exceptions[[ measure.to_s, ingredient&.id ]]
      row ? [ BigDecimal(row.quantity.to_s), row.unit ] : default_for(measure)
    end

    def default_for(measure)
      row = @defaults[measure.to_s]
      return [ BigDecimal(row.quantity.to_s), row.unit ] if row

      registry = KitchenMeasure.fetch(measure)
      [ registry.default_quantity, registry.default_unit ]
    end

    # `quantity` of `measure` as [quantity, unit] in grams/millilitres/etc.
    def resolve(quantity, measure:, ingredient:)
      per_measure, unit = conversion_for(measure, ingredient)
      [ BigDecimal(quantity.to_s) * per_measure, unit ]
    end

    def resolved_unit(measure, ingredient)
      conversion_for(measure, ingredient).last
    end

    def convertible?(measure, ingredient)
      MeasurementUnit.compatible?(resolved_unit(measure, ingredient), ingredient.base_unit)
    end
  end
end
