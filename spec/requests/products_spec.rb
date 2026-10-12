require "rails_helper"

RSpec.describe "Products" do
  describe "GET /products" do
    it "renders the index successfully" do
      create(:product)

      get products_path

      expect(response).to have_http_status(:success)
    end

    it "does not show archived products" do
      create(:product, name: "Bolo Arquivado", active: true, archived_at: Time.current)

      get products_path

      expect(response.body).not_to include("Bolo Arquivado")
    end

    it "asks for a weight and the acknowledgement on a cake sold by the kg" do
      cake = create(:product, :by_weight, name: "Bolo Chocomix")

      get products_path

      html = Nokogiri::HTML(response.body)
      options = html.css("select#weight_#{cake.id} option").map(&:text)
      expect(options).to eq([ "Selecione um peso", "1 kg", "1,5 kg", "2 kg", "2,5 kg", "3 kg", "3,5 kg", "4 kg" ])
      expect(html.at_css("input#weight_acknowledged_#{cake.id}[required]")).to be_present
      expect(response.body).to include("Nossos bolos podem apresentar variação de peso", "por kg")
    end

    it "lists active products and excludes inactive ones" do
      active = create(:product, active: true)
      inactive = create(:product, active: false)

      get products_path

      expect(response.body).to include(active.name)
      expect(response.body).not_to include(inactive.name)
    end

    it "filters products by category when category_id is given" do
      category_a = create(:category)
      category_b = create(:category)
      in_a = create(:product, category: category_a)
      in_b = create(:product, category: category_b)

      get products_path, params: { category_id: category_a.id }

      expect(response.body).to include(in_a.name)
      expect(response.body).not_to include(in_b.name)
    end

    it "ignores an unknown category_id and shows all products" do
      product = create(:product)

      get products_path, params: { category_id: 0 }

      expect(response).to have_http_status(:success)
      expect(response.body).to include(product.name)
    end

    it "titles the page and offers every category, marking the one shown" do
      doces = create(:category, name: "Doces")
      create(:category, name: "Salgados")

      get products_path, params: { category_id: doces.id }

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h1").text).to eq("Doces")
      expect(page.at_css("title").text).to eq("Doces — Rosescake")
      pills = page.css("nav[aria-label=Categorias] a")
      expect(pills.map(&:text)).to eq([ "Todos", "Doces", "Salgados" ])
      expect(pills.select { |pill| pill["aria-current"] == "page" }.map(&:text)).to eq([ "Doces" ])
    end

    it "calls the unfiltered page the menu and marks 'Todos'" do
      create(:category, name: "Doces")

      get products_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h1").text).to eq("Cardápio")
      expect(page.at_css("nav[aria-label=Categorias] a[aria-current=page]").text).to eq("Todos")
    end
  end
end
