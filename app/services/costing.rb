# Cost engine for the admin panel: ingredients -> recipes -> products -> orders.
#
# Everything here is BigDecimal arithmetic with an explicit rounding contract so
# that recalculating an untouched order always produces the exact same numbers.
module Costing
  MONEY_SCALE = 2      # anything that lands in a decimal(10,2) column
  QUANTITY_SCALE = 4   # shopping-list quantities
  RATE_SCALE = 10      # unit costs, multipliers, batch counts
  ROUNDING = :half_up

  class Error < StandardError; end
  class CircularRecipeError < Error; end
  class DepthExceededError < Error; end
  class MissingPeopleCountError < Error; end
  class InvalidPricingError < Error; end

  # Errors a controller should turn into a flash alert rather than a 500.
  RESCUABLE = [ Error, MeasurementUnit::Error ].freeze
end
