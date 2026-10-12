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

      expect(response.body).to include("Sem compras")
    end

    it "shows the ingredients as cards grouped by category" do
      create(:ingredient, name: "Açúcar Cristal", category: create(:ingredient_category, name: "Mercearia"))
      create(:ingredient, name: "Creme de Leite", category: create(:ingredient_category, name: "Laticínios"))

      get admin_ingredients_path

      groups = Nokogiri::HTML(response.body).css("details[open]")
      expect(groups.map { |group| group.at_css("summary h2").text }).to eq([ "Laticínios", "Mercearia" ])
    end

    it "finds ingredients by name ignoring accents" do
      create(:ingredient, name: "Açúcar Cristal")
      create(:ingredient, name: "Farinha de Trigo")

      get admin_ingredients_path(q: { name_unaccented_or_category_unaccented_i_cont: "acucar" })

      expect(response.body).to include("Açúcar Cristal")
      expect(response.body).not_to include("Farinha de Trigo")
    end

    it "filters by category, including the uncategorized bucket" do
      create(:ingredient, name: "Solto", category: nil)
      create(:ingredient, name: "Leite", category: create(:ingredient_category, name: "Laticínios"))

      get admin_ingredients_path(category: SearchableByCategory::BLANK_CATEGORY)

      expect(response.body).to include("Solto")
      expect(response.body).not_to include(">Leite<")
    end

    it "finds ingredients by category name ignoring accents" do
      create(:ingredient, name: "Leite", category: create(:ingredient_category, name: "Laticínios"))
      create(:ingredient, name: "Farinha de Trigo")

      get admin_ingredients_path(q: { name_unaccented_or_category_unaccented_i_cont: "laticinios" })

      expect(response.body).to include("Leite")
      expect(response.body).not_to include("Farinha de Trigo")
    end

    it "filters by category name" do
      create(:ingredient, name: "Leite", category: create(:ingredient_category, name: "Laticínios"))
      create(:ingredient, name: "Farinha de Trigo", category: create(:ingredient_category, name: "Mercearia"))

      get admin_ingredients_path(category: "Laticínios")

      expect(response.body).to include("Leite")
      expect(response.body).not_to include("Farinha de Trigo")
    end

    it "says when a search finds nothing" do
      create(:ingredient, name: "Leite")

      get admin_ingredients_path(q: { name_unaccented_or_category_unaccented_i_cont: "xyz" })

      expect(response.body).to include("Nenhum ingrediente encontrado")
    end
  end

  describe "GET /admin/ingredients/new" do
    it "offers the registered categories and a dialog to create a new one" do
      create(:ingredient_category, name: "Hortifruti")

      get new_admin_ingredient_path

      page = Nokogiri::HTML(response.body)
      expect(page.css("#ingredient_category_id option").map(&:text)).to eq([ "Sem categoria", "Hortifruti" ])
      expect(page.at_css("dialog form#new_ingredient_category_form")).to be_present
      # O form do dialog não pode estar aninhado no form do ingrediente.
      expect(page.at_css("form form")).to be_nil
    end
  end

  describe "POST /admin/ingredients" do
    it "creates an ingredient" do
      carnes = create(:ingredient_category, name: "Carnes")

      expect {
        post admin_ingredients_path, params: {
          ingredient: {
            name: "Picanha", category_id: carnes.id, base_unit: "kg",
            waste_percentage: "15.0", cooking_factor: "0.75", active: true
          }
        }
      }.to change(Ingredient, :count).by(1)

      expect(response).to redirect_to(admin_ingredients_path)
      expect(Ingredient.last.category).to eq(carnes)
    end

    it "creates an ingredient without a category" do
      post admin_ingredients_path, params: {
        ingredient: { name: "Picanha", category_id: "", base_unit: "kg", waste_percentage: "0", cooking_factor: "1" }
      }

      expect(Ingredient.find_by(name: "Picanha").category).to be_nil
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
