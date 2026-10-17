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

    it "links each card's name to its product page" do
      product = create(:product, name: "Bolo Matilda")

      get products_path

      link = Nokogiri::HTML(response.body).at_css("h3 a[href='#{product_path(product)}']")
      expect(link.text.strip).to eq("Bolo Matilda")
    end
  end

  describe "GET /products/:id" do
    it "shows the product with its full description and price" do
      product = create(:product, name: "Bolo Matilda", description: "Massa de chocolate e recheio de brigadeiro.", price: 120)

      get product_path(product)

      expect(response).to have_http_status(:success)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h1").text).to eq("Bolo Matilda")
      expect(page.at_css("title").text).to eq("Bolo Matilda — Rosescake")
      expect(response.body).to include("Massa de chocolate e recheio de brigadeiro.", Product.new(price: 120).formatted_price)
    end

    it "is not found for an inactive product" do
      product = create(:product, active: false)

      get product_path(product)

      expect(response).to have_http_status(:not_found)
    end

    it "is not found for an archived product" do
      product = create(:product, archived_at: Time.current)

      get product_path(product)

      expect(response).to have_http_status(:not_found)
    end

    it "asks for a weight and the acknowledgement on a cake sold by the kg" do
      cake = create(:product, :by_weight)

      get product_path(cake)

      html = Nokogiri::HTML(response.body)
      expect(html.at_css("select#weight_#{cake.id}[required]")).to be_present
      expect(html.at_css("input#weight_acknowledged_#{cake.id}[required]")).to be_present
    end

    it "recommends other products of the same category only" do
      category = create(:category)
      product = create(:product, category: category, name: "Bolo Matilda")
      sibling = create(:product, category: category, name: "Bolo Alpino")
      other = create(:product, name: "Coxinha")

      get product_path(product)

      related = Nokogiri::HTML(response.body).css("section[aria-labelledby=related-heading] h3").map { |h| h.text.strip }
      expect(related).to eq([ sibling.name ])
      expect(related).not_to include(other.name, product.name)
    end

    it "shows a thumbnail for each photo, the main one first" do
      product = create(:product, name: "Bolo Matilda")
      product.image.attach(banner_file)
      product.photos.attach(banner_file, banner_file)

      get product_path(product)

      page = Nokogiri::HTML(response.body)
      thumbs = page.css("[data-controller=gallery] [data-gallery-target=thumb]")
      expect(thumbs.map { |thumb| thumb["aria-label"] }).to eq([ "Ver foto 1 de 3", "Ver foto 2 de 3", "Ver foto 3 de 3" ])
      expect(page.css("[data-gallery-target=slide]").first["alt"]).to eq("Bolo Matilda — foto 1 de 3")
      expect(page.at_css("dialog[data-gallery-target=dialog]")).to be_present
    end

    it "skips the thumbnails when there is a single photo" do
      product = create(:product)
      product.image.attach(banner_file)

      get product_path(product)

      page = Nokogiri::HTML(response.body)
      expect(page.css("[data-gallery-target=slide]").size).to eq(1)
      expect(page.css("[data-gallery-target=thumb]")).to be_empty
    end
  end
end
