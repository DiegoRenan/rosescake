require "rails_helper"

RSpec.describe "Admin::RecipeItems" do
  before { sign_in create(:admin_user) }

  let(:recipe) { create(:recipe, yield_quantity: 10, yield_unit: "porcao") }

  describe "POST /admin/recipes/:recipe_id/items" do
    it "adds an ingredient to the recipe" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "1", unit: "kg" }
        }
      }.to change(RecipeItem, :count).by(1)

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.items.first.component).to eq(ingredient)
    end

    it "adds another recipe as a component" do
      sub_recipe = create(:recipe, yield_unit: "porcao")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Recipe-#{sub_recipe.id}", quantity: "2", unit: "porcao" }
        }
      }.to change(RecipeItem, :count).by(1)

      expect(recipe.items.first.component).to eq(sub_recipe)
    end

    it "rejects a unit from another dimension" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "1", unit: "l" }
        }
      }.not_to change(RecipeItem, :count)

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(flash[:alert]).to include("não é compatível")
    end

    it "rejects a component that would create a cycle" do
      other = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: other, component: recipe, quantity: 1, unit: "porcao")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Recipe-#{other.id}", quantity: "1", unit: "porcao" }
        }
      }.not_to change(RecipeItem, :count)

      expect(flash[:alert]).to include("circular")
    end

    it "refuses a component type outside the whitelist" do
      product = create(:product)

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Product-#{product.id}", quantity: "1", unit: "kg" }
        }
      }.not_to change(RecipeItem, :count)
    end
  end

  describe "DELETE /admin/recipes/:recipe_id/items/:id" do
    it "removes the item" do
      item = create(:recipe_item, recipe: recipe)

      expect { delete admin_recipe_item_path(recipe, item) }.to change(RecipeItem, :count).by(-1)

      expect(response).to redirect_to(admin_recipe_path(recipe))
    end
  end
end
