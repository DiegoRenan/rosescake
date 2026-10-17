module Admin
  # "Quero 1 kg desta receita": every line scaled to another yield. A GET that
  # only calculates; the recipe is never touched.
  class RecipeSimulationsController < BaseController
    def show
      @recipe = Recipe.find(params[:recipe_id])
      authorize @recipe, :show?

      @quantity = params[:quantity].presence || QuantityInput.format(@recipe.yield_quantity)
      @unit = params[:unit].presence || @recipe.yield_unit
      return if params[:quantity].blank?

      @scaling = Costing::Scaling.for_recipe(@recipe, quantity: @quantity, unit: @unit, price_book: Costing::PriceBook.new)
    rescue *Costing::RESCUABLE => e
      @error = e.message
    end
  end
end
