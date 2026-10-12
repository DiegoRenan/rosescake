require "rails_helper"

RSpec.describe "Admin::RecipeItems" do
  before { sign_in create(:admin_user) }

  let(:recipe) { create(:recipe, yield_quantity: 10, yield_unit: "porcao") }

  describe "POST /admin/recipes/:recipe_id/items" do
    it "returns to the recipe screen keeping its way back" do
      ingredient = create(:ingredient, base_unit: "kg")

      post admin_recipe_items_path(recipe, trail: "product-4"), params: {
        recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "1", unit: "kg" }
      }

      expect(response).to redirect_to(admin_recipe_path(recipe, trail: "product-4"))
    end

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

    it "reads a fraction as typed in a recipe booklet" do
      ingredient = create(:ingredient, base_unit: "kg")

      post admin_recipe_items_path(recipe), params: {
        recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "1 1/2", unit: "kg" }
      }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.items.sole.quantity).to eq(BigDecimal("1.5"))
    end

    it "shows unreadable quantities back as typed, with the error" do
      ingredient = create(:ingredient, base_unit: "kg")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "meia", unit: "kg" }
        }
      }.not_to change(RecipeItem, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_recipe_items_path(recipe)}']")
      expect(form.at_css("input[name='recipe_item[quantity]']")["value"]).to eq("meia")
      expect(response.body).to include("não é um número")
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

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("não é compatível")
    end

    it "keeps what was typed when the line does not save" do
      ingredient = create(:ingredient, base_unit: "kg")

      post admin_recipe_items_path(recipe), params: {
        recipe_item: { component: "Ingredient-#{ingredient.id}", quantity: "1 1/4", unit: "l" }
      }

      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_recipe_items_path(recipe)}']")
      expect(form.at_css("option[selected][value='Ingredient-#{ingredient.id}']")).to be_present
      expect(form.at_css("input[name='recipe_item[quantity]']")["value"]).to eq("1,25")
      expect(form.at_css("select[name='recipe_item[unit]'] option[selected]")["value"]).to eq("l")
    end

    it "rejects a component that would create a cycle" do
      other = create(:recipe, yield_unit: "porcao")
      create(:recipe_item, :for_recipe, recipe: other, component: recipe, quantity: 1, unit: "porcao")

      expect {
        post admin_recipe_items_path(recipe), params: {
          recipe_item: { component: "Recipe-#{other.id}", quantity: "1", unit: "porcao" }
        }
      }.not_to change(RecipeItem, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("circular")
    end

    context "with a household measure the ingredient has no conversion for" do
      let(:flour) { create(:ingredient, name: "Farinha", base_unit: "kg") }
      let(:item_params) { { component: "Ingredient-#{flour.id}", quantity: "2", unit: "colher_sopa" } }

      it "asks how much one measure weighs, keeping the line as typed" do
        expect {
          post admin_recipe_items_path(recipe), params: { recipe_item: item_params }
        }.not_to change(RecipeItem, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Quanto pesa 1 colher de sopa de Farinha?")
        expect(response.body).to include(%(value="Ingredient-#{flour.id}"))
      end

      it "saves the answer as an exception for the ingredient and adds the line" do
        expect {
          post admin_recipe_items_path(recipe), params: {
            recipe_item: item_params, measure_conversion: { quantity: "7.5", unit: "g" }
          }
        }.to change(RecipeItem, :count).by(1).and change(MeasureConversion.exceptions, :count).by(1)

        expect(response).to redirect_to(admin_recipe_path(recipe))
        expect(flash[:notice]).to include("1 colher de sopa de Farinha = 7,5 g")
        expect(MeasureConversion.exceptions.last).to have_attributes(measure: "colher_sopa", ingredient: flour)
      end

      it "takes the measure and the ingredient from the line, not the request" do
        other = create(:ingredient, base_unit: "kg")

        post admin_recipe_items_path(recipe), params: {
          recipe_item: item_params,
          measure_conversion: { quantity: "7.5", unit: "g", measure: "xicara", ingredient_id: other.id }
        }

        expect(MeasureConversion.exceptions.last).to have_attributes(measure: "colher_sopa", ingredient: flour)
      end

      it "saves nothing when the answer does not fit the ingredient" do
        expect {
          post admin_recipe_items_path(recipe), params: {
            recipe_item: item_params, measure_conversion: { quantity: "15", unit: "ml" }
          }
        }.not_to change { [ RecipeItem.count, MeasureConversion.count ] }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("não é compatível")
      end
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

  describe "GET /admin/recipes/:recipe_id/items/:id/edit" do
    it "shows the recipe with that line's quantity as a form" do
      item = create(:recipe_item, recipe: recipe, quantity: 2, unit: "kg")

      get edit_admin_recipe_item_path(recipe, item)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(action="#{admin_recipe_item_path(recipe, item)}"))
      expect(response.body).to include(%(data-turbo-frame="_top"))
    end
  end

  describe "PATCH /admin/recipes/:recipe_id/items/:id" do
    it "changes the quantity and unit" do
      item = create(:recipe_item, recipe: recipe, quantity: 2, unit: "kg")

      patch admin_recipe_item_path(recipe, item), params: { recipe_item: { quantity: "1/2", unit: "g" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(item.reload).to have_attributes(quantity: BigDecimal("0.5"), unit: "g")
    end

    it "keeps the component even if another one is sent" do
      item = create(:recipe_item, recipe: recipe)
      other = create(:ingredient, base_unit: "kg")

      patch admin_recipe_item_path(recipe, item), params: {
        recipe_item: { component: "Ingredient-#{other.id}", quantity: "3", unit: "kg" }
      }

      expect(item.reload.component).not_to eq(other)
    end

    it "shows the form again with the error for an incompatible unit" do
      item = create(:recipe_item, recipe: recipe, quantity: 2, unit: "kg")

      patch admin_recipe_item_path(recipe, item), params: { recipe_item: { quantity: "2", unit: "ml" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("não é compatível")
      expect(item.reload.unit).to eq("kg")
    end

    it "only finds lines of the recipe in the URL" do
      other_item = create(:recipe_item)

      patch admin_recipe_item_path(recipe, other_item), params: { recipe_item: { quantity: "9" } }

      expect(response).to have_http_status(:not_found)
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
