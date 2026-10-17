require "rails_helper"

RSpec.describe "Admin::RecipeDrafts" do
  before { sign_in create(:admin_user) }

  let!(:flour) { create(:ingredient, name: "Farinha de Trigo", base_unit: "kg") }
  let!(:milk) { create(:ingredient, name: "Leite Integral", base_unit: "l") }

  def start_draft_with(*ingredients)
    post admin_recipe_draft_path
    ingredients.each { |ingredient| post admin_recipe_draft_items_path, params: { ingredient_id: ingredient.id } }
  end

  describe "POST /admin/recipe_draft" do
    it "opens a draft and shows an add button on each ingredient card" do
      get admin_ingredients_path
      expect(response.body).not_to include("Adicionar à receita")

      post admin_recipe_draft_path
      expect(response).to redirect_to(admin_ingredients_path)

      get admin_ingredients_path
      expect(response.body).to include("Adicionar à receita")
      expect(response.body).to include("Busque um ingrediente")
    end
  end

  describe "POST /admin/recipe_draft/items" do
    it "adds an ingredient without leaving the page" do
      post admin_recipe_draft_path

      post admin_recipe_draft_items_path, params: { ingredient_id: flour.id }, as: :turbo_stream

      expect(response.media_type).to eq(Mime[:turbo_stream])
      expect(response.body).to include("turbo-stream action=\"replace\" target=\"recipe_draft\"")
      expect(response.body).to include("target=\"recipe_draft_ingredient_#{flour.id}\"")
      expect(response.body).to include("Na receita")
    end

    it "keeps the picked ingredients across searches" do
      start_draft_with(flour)

      get admin_ingredients_path(q: { name_unaccented_or_category_unaccented_i_cont: "leite" })

      panel = Nokogiri::HTML(response.body).at_css("#recipe_draft")
      expect(panel.text).to include("Farinha de Trigo")
      expect(panel.text).to include("1 ingrediente escolhido")
    end

    it "refuses an inactive ingredient" do
      post admin_recipe_draft_path
      inactive = create(:ingredient, active: false)

      post admin_recipe_draft_items_path, params: { ingredient_id: inactive.id }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /admin/recipe_draft/items/:id" do
    it "takes the ingredient out and drops its line from the review screen" do
      start_draft_with(flour, milk)

      delete admin_recipe_draft_item_path(flour), as: :turbo_stream

      expect(response.body).to include("turbo-stream action=\"remove\" target=\"recipe_draft_line_#{flour.id}\"")
      get admin_recipe_draft_path
      expect(response.body).not_to include("Farinha de Trigo")
      expect(response.body).to include("Leite Integral")
    end
  end

  describe "GET /admin/recipe_draft" do
    it "lists the picked ingredients with unit options of their own dimension" do
      start_draft_with(flour, milk)

      get admin_recipe_draft_path

      page = Nokogiri::HTML(response.body)
      expect(page.css("select[name='lines[#{flour.id}][unit]'] option").map { _1["value"] }).to include("kg", "g")
      expect(page.css("select[name='lines[#{flour.id}][unit]'] option").map { _1["value"] }).not_to include("ml")
      expect(page.at_css("select[name='lines[#{milk.id}][unit]'] option[selected]")["value"]).to eq("l")
    end

    it "sends an empty draft back to the ingredients" do
      post admin_recipe_draft_path

      get admin_recipe_draft_path

      expect(response).to redirect_to(admin_ingredients_path)
    end
  end

  describe "POST /admin/recipe_draft/completion" do
    it "creates the recipe with every line and closes the draft" do
      start_draft_with(flour, milk)

      expect {
        post admin_recipe_draft_completion_path, params: {
          recipe: { name: "Massa de Pão de Ló", yield_quantity: "12", yield_unit: "porcao" },
          lines: {
            flour.id => { quantity: "1/2", unit: "kg", measured_cooked: "0" },
            milk.id => { quantity: "300", unit: "ml", measured_cooked: "0" }
          }
        }
      }.to change(Recipe, :count).by(1).and change(RecipeItem, :count).by(2)

      recipe = Recipe.find_by!(name: "Massa de Pão de Ló")
      expect(response).to redirect_to(admin_recipe_path(recipe))
      expect(recipe).to be_incomplete
      expect(recipe.items.map { [ _1.component, _1.quantity, _1.unit ] })
        .to eq([ [ flour, BigDecimal("0.5"), "kg" ], [ milk, BigDecimal("300"), "ml" ] ])

      get admin_ingredients_path
      expect(response.body).not_to include("Adicionar à receita")
    end

    it "saves nothing and shows the reason on the line when an amount is wrong" do
      start_draft_with(flour, milk)

      expect {
        post admin_recipe_draft_completion_path, params: {
          recipe: { name: "Massa", yield_quantity: "1", yield_unit: "porcao" },
          lines: {
            flour.id => { quantity: "1", unit: "ml" },
            milk.id => { quantity: "200", unit: "ml" }
          }
        }
      }.not_to change(Recipe, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      line = Nokogiri::HTML(response.body).at_css("#recipe_draft_line_#{flour.id}")
      expect(line.text).to include("não é compatível com a unidade de Farinha de Trigo")
      expect(response.body).to include("value=\"200\"")
    end

    it "asks for a name, keeping the lines" do
      start_draft_with(flour)

      post admin_recipe_draft_completion_path, params: {
        recipe: { name: "", yield_quantity: "1", yield_unit: "porcao" },
        lines: { flour.id => { quantity: "1", unit: "kg" } }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Nome não pode ficar em branco")
      expect(response.body).to include("recipe_draft_line_#{flour.id}")
    end

    it "refuses a recipe without ingredients" do
      post admin_recipe_draft_path

      expect {
        post admin_recipe_draft_completion_path, params: { recipe: { name: "Vazia" } }
      }.not_to change(Recipe, :count)

      expect(response).to redirect_to(admin_ingredients_path)
    end
  end

  describe "DELETE /admin/recipe_draft" do
    it "discards the draft" do
      start_draft_with(flour)

      delete admin_recipe_draft_path

      expect(response).to redirect_to(admin_ingredients_path)
      get admin_ingredients_path
      expect(response.body).not_to include("recipe_draft_title")
    end
  end
end
