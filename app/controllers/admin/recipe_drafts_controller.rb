module Admin
  class RecipeDraftsController < BaseController
    include RecipeDrafting

    before_action :authorize_recipe

    # "Nova receita" on the ingredients page: opens an empty draft and goes back
    # there, where each ingredient card now has "Adicionar à receita".
    def create
      recipe_draft.start
      save_recipe_draft

      redirect_to admin_ingredients_path,
                  notice: "Nova receita iniciada. Busque os ingredientes e adicione cada um à receita."
    end

    # The review screen: each picked ingredient with its amount, plus the name.
    def show
      if recipe_draft.empty?
        redirect_to admin_ingredients_path, alert: "Adicione ao menos um ingrediente antes de concluir a receita."
        return
      end

      @recipe = Recipe.new
      @lines = recipe_draft.ingredients.map { |ingredient| RecipeItem.new(component: ingredient, unit: ingredient.base_unit) }
    end

    def destroy
      recipe_draft.discard
      save_recipe_draft

      redirect_to admin_ingredients_path, notice: "Receita descartada."
    end

    private

    def authorize_recipe
      authorize Recipe, :create?
    end
  end
end
