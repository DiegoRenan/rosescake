module Admin
  class IngredientCategoriesController < BaseController
    include CategoryManagement

    private

    def category_class = IngredientCategory
    def owner_class = Ingredient
  end
end
