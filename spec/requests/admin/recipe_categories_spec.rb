require "rails_helper"

RSpec.describe "Admin::RecipeCategories" do
  before { sign_in create(:admin_user) }

  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }

  describe "GET /admin/recipe_categories" do
    it "lists the categories with how many recipes each has" do
      laticinios = create(:recipe_category, name: "Recheio")
      create_list(:recipe, 2, category: laticinios)
      create(:recipe_category, name: "Calda")

      get admin_recipe_categories_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Recheio", "Calda")
    end
  end

  describe "POST /admin/recipe_categories" do
    it "creates a category from the CRUD screen" do
      expect {
        post admin_recipe_categories_path, params: { recipe_category: { name: "Cobertura" } }, headers: turbo_stream
      }.to change(RecipeCategory, :count).by(1)

      expect(response).to redirect_to(admin_recipe_categories_path)
    end

    it "re-renders with errors for a duplicated name" do
      create(:recipe_category, name: "Cobertura")

      post admin_recipe_categories_path, params: { recipe_category: { name: "cobertura" } }

      expect(response).to have_http_status(:unprocessable_entity)
    end

    context "from the recipe form dialog" do
      it "sends the category field back with the new category selected" do
        post admin_recipe_categories_path,
             params: { inline: 1, recipe_category: { name: "Cobertura" } }, headers: turbo_stream

        expect(response).to have_http_status(:success)
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")

        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[recipe_category_field new_recipe_category_form])

        selected = streams.first.at_css("template").inner_html
        expect(Nokogiri::HTML(selected).at_css("option[selected]").text).to eq("Cobertura")
        expect(response.body).to include('data-saved="true"')
      end

      it "keeps the dialog open with the errors when the name is invalid" do
        post admin_recipe_categories_path,
             params: { inline: 1, recipe_category: { name: "" } }, headers: turbo_stream

        expect(response).to have_http_status(:unprocessable_entity)
        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[new_recipe_category_form])
        expect(response.body).not_to include('data-saved="true"')
      end
    end
  end

  describe "PATCH /admin/recipe_categories/:id" do
    it "renames a category" do
      category = create(:recipe_category, name: "Recheios")

      patch admin_recipe_category_path(category), params: { recipe_category: { name: "Recheio" } }

      expect(response).to redirect_to(admin_recipe_categories_path)
      expect(category.reload.name).to eq("Recheio")
    end
  end

  describe "DELETE /admin/recipe_categories/:id" do
    it "removes an unused category" do
      category = create(:recipe_category)

      expect { delete admin_recipe_category_path(category) }.to change(RecipeCategory, :count).by(-1)
    end

    it "keeps a category that still has recipes" do
      category = create(:recipe_category)
      create(:recipe, category: category)

      expect { delete admin_recipe_category_path(category) }.not_to change(RecipeCategory, :count)
      expect(flash[:alert]).to be_present
    end
  end
end
