# The recipe screen and everything that redirects back to it (items, the
# status change) keep the RecipeTrail, so "Voltar" still knows the way after
# a line is added or the recipe is edited.
module RecipeTrailing
  extend ActiveSupport::Concern

  included do
    helper_method :recipe_trail
  end

  private

  def recipe_trail
    @recipe_trail ||= RecipeTrail.parse(params[:trail])
  end

  def recipe_screen_path(recipe)
    admin_recipe_path(recipe, **recipe_trail.to_params)
  end
end
