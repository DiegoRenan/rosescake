module Costing
  # Roughly how much a recipe makes, by adding up what goes into it: the net
  # quantity of every ingredient line, sub-recipes already exploded. Raw weight,
  # before anything evaporates in the pan — an estimate, not a yield.
  #
  # Mass and volume are added at 1 ml ≈ 1 g, which holds well enough for milk,
  # cream and syrups. Ingredients counted in units (eggs, a chocolate bar) have
  # no weight in the data, so they are left out and listed instead.
  class YieldEstimate
    # How far a declared yield can be from the ingredients before it looks like
    # a typo. Generous on purpose: syrups reduce, doughs take in water, and a few
    # uncounted eggs pull the estimate down.
    MISMATCH_FACTOR = 3

    attr_reader :mass, :volume, :uncounted

    def initialize(lines)
      @mass = BigDecimal(0)    # grams
      @volume = BigDecimal(0)  # millilitres
      uncounted = {}

      lines.each do |line|
        case MeasurementUnit.fetch(line.base_unit).dimension
        when :mass then @mass += MeasurementUnit.convert(line.net_quantity, from: line.base_unit, to: "g")
        when :volume then @volume += MeasurementUnit.convert(line.net_quantity, from: line.base_unit, to: "ml")
        else
          entry = uncounted[line.ingredient_id] ||= { name: line.ingredient_name, quantity: BigDecimal(0), unit: line.base_unit }
          entry[:quantity] += line.net_quantity
        end
      end

      @uncounted = uncounted.values
    end

    # In grams or millilitres, whichever `unit` says.
    def total
      mass + volume
    end

    def liquid?
      volume > mass
    end

    def unit
      liquid? ? "ml" : "g"
    end

    def empty?
      total.zero?
    end

    # Whether a yield written in g/kg/ml/l is way off from what goes in, like a
    # recipe of 633 g of ingredients declared as yielding "1 g" — which makes
    # every gram of it cost the whole batch wherever it is used. Units and
    # portions have no weight to compare with.
    def far_from?(quantity, unit)
      dimension = MeasurementUnit.fetch(unit).dimension
      return false if empty? || !dimension.in?(%i[mass volume])

      declared = MeasurementUnit.convert(quantity, from: unit, to: dimension == :mass ? "g" : "ml")
      return true unless declared.positive?

      ratio = total / declared
      ratio > MISMATCH_FACTOR || ratio < BigDecimal(1) / MISMATCH_FACTOR
    end
  end
end
