module Admin
  # "Quero 1 kg desta receita": every line scaled to another yield. A GET that
  # only calculates; the recipe is never touched. Opened without a measure, it
  # shows the recipe as registered (see start_measure), to be changed from there.
  class RecipeSimulationsController < BaseController
    def show
      @recipe = Recipe.find(params[:recipe_id])
      authorize @recipe, :show?

      price_book = Costing::PriceBook.new
      @estimate = @recipe.yield_estimate(price_book)
      @units = Costing::Scaling.recipe_units(@recipe, @estimate)
      start_quantity, start_unit = start_measure
      @quantity = params[:quantity].presence || QuantityInput.format(start_quantity)
      @unit = params[:unit].presence || start_unit

      @scaling = Costing::Scaling.for_recipe(@recipe, quantity: @quantity, unit: @unit, price_book: price_book)
    rescue *Costing::RESCUABLE => e
      @error = e.message
    end

    private

    # Where the simulation opens: as registered, read in g or kg. A yield in
    # units or portions opens at what its ingredients weigh, as the product
    # does, since that is the measure the admin weighs out; units stay in the
    # select.
    def start_measure
      if Costing::Scaling.weighable?(@recipe, @estimate)
        MeasurementUnit.readable(@estimate.total.round, @estimate.unit)
      else
        MeasurementUnit.readable(@recipe.yield_quantity, @recipe.yield_unit)
      end
    end
  end
end
