require "rails_helper"

RSpec.describe "Admin::Recipes" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/recipes" do
    it "lists recipes with their cost" do
      recipe = create(:recipe, name: "Arroz Branco", yield_quantity: 10, yield_unit: "porcao")
      rice = create(:ingredient, base_unit: "kg")
      create(:purchase, ingredient: rice, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      get admin_recipes_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Arroz Branco")
      expect(response.body).to include("R$ 6,40")
    end
  end

  describe "GET /admin/recipes/:id" do
    it "shows the composition and the cost per yield" do
      recipe = create(:recipe, yield_quantity: 10, yield_unit: "porcao")
      rice = create(:ingredient, name: "Arroz", base_unit: "kg")
      create(:purchase, ingredient: rice, quantity: 5, unit: "kg", amount_paid: "32.00")
      create(:recipe_item, recipe: recipe, component: rice, quantity: 1, unit: "kg")

      get admin_recipe_path(recipe)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Arroz")
      expect(response.body).to include("R$ 0,64")
    end

    it "warns about ingredients with no purchases" do
      recipe = create(:recipe)
      create(:recipe_item, recipe: recipe, component: create(:ingredient, name: "Sal"))

      get admin_recipe_path(recipe)

      expect(response.body).to include("Custo subestimado")
    end
  end

  describe "POST /admin/recipes" do
    it "creates a recipe" do
      expect {
        post admin_recipes_path, params: {
          recipe: { name: "Vinagrete", yield_quantity: "10", yield_unit: "porcao", active: true }
        }
      }.to change(Recipe, :count).by(1)

      expect(response).to redirect_to(admin_recipe_path(Recipe.last))
    end

    it "re-renders with errors for a zero yield" do
      expect {
        post admin_recipes_path, params: {
          recipe: { name: "Vinagrete", yield_quantity: "0", yield_unit: "porcao" }
        }
      }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /admin/recipes/:id" do
    it "updates a recipe" do
      recipe = create(:recipe)

      patch admin_recipe_path(recipe), params: { recipe: { name: "Novo nome" } }

      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe.reload.name).to eq("Novo nome")
    end
  end

  describe "DELETE /admin/recipes/:id" do
    it "removes a recipe" do
      recipe = create(:recipe)

      expect { delete admin_recipe_path(recipe) }.to change(Recipe, :count).by(-1)
    end

    it "refuses to remove a recipe used by another recipe" do
      sub_recipe = create(:recipe)
      create(:recipe_item, :for_recipe, recipe: create(:recipe), component: sub_recipe)

      expect { delete admin_recipe_path(sub_recipe) }.not_to change(Recipe, :count)

      expect(response).to redirect_to(admin_recipes_path)
      expect(flash[:alert]).to be_present
    end
  end

  describe "GET /admin/recipes with a status filter" do
    it "shows only the recipes with that status" do
      incomplete = create(:recipe, :incomplete, name: "Massa Pendente")
      complete = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "incomplete")

      expect(response.body).to include(incomplete.name)
      expect(response.body).not_to include(complete.name)
    end

    it "shows every recipe when no filter is given" do
      incomplete = create(:recipe, :incomplete, name: "Massa Pendente")
      complete = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path

      expect(response.body).to include(incomplete.name, complete.name)
    end

    # A hand-edited or stale `?status=` should not blank the screen.
    it "falls back to every recipe for an unrecognised status" do
      recipe = create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "banana")

      expect(response).to have_http_status(:success)
      expect(response.body).to include(recipe.name)
    end

    it "says so when the filter matches nothing" do
      create(:recipe, name: "Massa Conferida")

      get admin_recipes_path(status: "incomplete")

      expect(response.body).to include("Nenhuma receita com esse status")
    end
  end
end
