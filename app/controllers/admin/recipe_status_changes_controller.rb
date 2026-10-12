module Admin
  # Marking a recipe incomplete is the one status change with a blast radius:
  # products already built from that recipe keep it, but their own costing can
  # no longer be trusted. So the admin sees those products first and confirms.
  class RecipeStatusChangesController < BaseController
    include RecipeTrailing

    before_action :set_recipe

    def new
      @affected_products = affected_products
    end

    def create
      Recipes::MarkIncomplete.call(recipe: @recipe)

      redirect_to recipe_screen_path(@recipe), notice: confirmation_notice
    end

    private

    def set_recipe
      @recipe = Recipe.find(params[:recipe_id])
      authorize @recipe, :update?
    end

    # The same set the job will move, so the screen and the cascade agree.
    def affected_products
      Product.where(id: @recipe.affected_product_ids).includes(:category).order(:position, :name)
    end

    # The cascade runs in the background, so the count is not known here.
    def confirmation_notice
      "Receita marcada como incompleta. Os produtos afetados estão sendo atualizados."
    end
  end
end
