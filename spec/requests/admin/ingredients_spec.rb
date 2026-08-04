require "rails_helper"

RSpec.describe "Admin::Ingredients" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/ingredients" do
    it "lists ingredients" do
      create(:ingredient, name: "Picanha")
      get admin_ingredients_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Picanha")
    end

    it "flags an ingredient that was never purchased" do
      create(:ingredient)
      get admin_ingredients_path

      expect(response.body).to include("sem compras")
    end
  end

  describe "POST /admin/ingredients" do
    it "creates an ingredient" do
      expect {
        post admin_ingredients_path, params: {
          ingredient: {
            name: "Picanha", category: "Carnes", base_unit: "kg",
            waste_percentage: "15.0", cooking_factor: "0.75", active: true
          }
        }
      }.to change(Ingredient, :count).by(1)

      expect(response).to redirect_to(admin_ingredients_path)
    end

    it "re-renders with errors for an invalid waste percentage" do
      expect {
        post admin_ingredients_path, params: {
          ingredient: { name: "Picanha", base_unit: "kg", waste_percentage: "100", cooking_factor: "1" }
        }
      }.not_to change(Ingredient, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /admin/ingredients/:id" do
    it "updates an ingredient" do
      ingredient = create(:ingredient)

      patch admin_ingredient_path(ingredient), params: { ingredient: { name: "Novo nome" } }

      expect(response).to redirect_to(admin_ingredients_path)
      expect(ingredient.reload.name).to eq("Novo nome")
    end
  end

  describe "DELETE /admin/ingredients/:id" do
    it "removes an ingredient" do
      ingredient = create(:ingredient)

      expect { delete admin_ingredient_path(ingredient) }.to change(Ingredient, :count).by(-1)
    end
  end
end
