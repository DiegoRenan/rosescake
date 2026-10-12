module Admin
  class RecipeCategoriesController < BaseController
    include CategoryManagement

    private

    def category_class = RecipeCategory
    def owner_class = Recipe
  end
end
