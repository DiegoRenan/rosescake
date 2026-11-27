require "rails_helper"

RSpec.describe "Admin::IngredientCategories" do
  before { sign_in create(:admin_user) }

  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }

  describe "GET /admin/ingredient_categories" do
    it "lists the categories with how many ingredients each has" do
      laticinios = create(:ingredient_category, name: "Laticínios")
      create_list(:ingredient, 2, category: laticinios)
      create(:ingredient_category, name: "Embalagem")

      get admin_ingredient_categories_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Laticínios", "Embalagem")
    end
  end

  describe "GET /admin/ingredient_categories on a phone" do
    it "counts the ingredients of each in Portuguese" do
      create_list(:ingredient, 2, category: create(:ingredient_category, name: "Laticínios"))
      create(:ingredient, category: create(:ingredient_category, name: "Massas"))

      get admin_ingredient_categories_path

      counts = Nokogiri::HTML(response.body).css("ul li").map { |li| li.text.squish[/\d+ \p{L}+/] }.compact
      expect(counts).to eq([ "2 ingredientes", "1 ingrediente" ])
    end
  end

  describe "POST /admin/ingredient_categories" do
    it "creates a category from the CRUD screen" do
      expect {
        post admin_ingredient_categories_path, params: { ingredient_category: { name: "Bebidas" } }, headers: turbo_stream
      }.to change(IngredientCategory, :count).by(1)

      expect(response).to redirect_to(admin_ingredient_categories_path)
    end

    it "re-renders with errors for a duplicated name" do
      create(:ingredient_category, name: "Bebidas")

      post admin_ingredient_categories_path, params: { ingredient_category: { name: "bebidas" } }

      expect(response).to have_http_status(:unprocessable_entity)
    end

    context "from the ingredient form dialog" do
      it "sends the category field back with the new category selected" do
        post admin_ingredient_categories_path,
             params: { inline: 1, ingredient_category: { name: "Bebidas" } }, headers: turbo_stream

        expect(response).to have_http_status(:success)
        expect(response.media_type).to eq("text/vnd.turbo-stream.html")

        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[ingredient_category_field new_ingredient_category_form])

        selected = streams.first.at_css("template").inner_html
        expect(Nokogiri::HTML(selected).at_css("option[selected]").text).to eq("Bebidas")
        expect(response.body).to include('data-saved="true"')
      end

      it "keeps the dialog open with the errors when the name is invalid" do
        post admin_ingredient_categories_path,
             params: { inline: 1, ingredient_category: { name: "" } }, headers: turbo_stream

        expect(response).to have_http_status(:unprocessable_entity)
        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[new_ingredient_category_form])
        expect(response.body).not_to include('data-saved="true"')
      end
    end
  end

  describe "PATCH /admin/ingredient_categories/:id" do
    it "renames a category" do
      category = create(:ingredient_category, name: "Laticinios")

      patch admin_ingredient_category_path(category), params: { ingredient_category: { name: "Laticínios" } }

      expect(response).to redirect_to(admin_ingredient_categories_path)
      expect(category.reload.name).to eq("Laticínios")
    end
  end

  describe "DELETE /admin/ingredient_categories/:id" do
    it "removes an unused category" do
      category = create(:ingredient_category)

      expect { delete admin_ingredient_category_path(category) }.to change(IngredientCategory, :count).by(-1)
    end

    it "keeps a category that still has ingredients" do
      category = create(:ingredient_category)
      create(:ingredient, category: category)

      expect { delete admin_ingredient_category_path(category) }.not_to change(IngredientCategory, :count)
      expect(flash[:alert]).to be_present
    end
  end
end
