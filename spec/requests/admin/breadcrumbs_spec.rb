require "rails_helper"

# The "você está em" bar on the inner screens of the shop-facing sections.
# Product and recipe screens are covered with their own specs.
RSpec.describe "Admin breadcrumbs" do
  before { sign_in create(:admin_user) }

  # [text, href] of each step, the current one last.
  def breadcrumbs
    Nokogiri::HTML(response.body).css("nav[aria-label='Você está em'] li").map do |crumb|
      [ crumb.text.squish, crumb.at_css("a")&.[]("href") ]
    end
  end

  def expect_crumbs(path, *crumbs)
    get path

    expect(response).to have_http_status(:success)
    expect(breadcrumbs).to eq(crumbs)
    # The loose "← Voltar" link gave way to the bar's own button.
    page = Nokogiri::HTML(response.body)
    expect(page.css("main a").count { |link| link.text.include?("Voltar") }).to eq(1)
  end

  describe "categories" do
    it "shows the way on the new and edit screens" do
      category = create(:category, name: "Doces")
      list = [ "Seção Categorias", admin_categories_path ]

      expect_crumbs new_admin_category_path, list, [ "Você está aqui Nova categoria", nil ]
      expect_crumbs edit_admin_category_path(category), list, [ "Você está aqui · Categoria Doces", nil ]
    end

    it "keeps the saved name after an invalid update" do
      category = create(:category, name: "Doces")

      patch admin_category_path(category), params: { category: { name: "" } }

      expect(breadcrumbs.last).to eq([ "Você está aqui · Categoria Doces", nil ])
    end
  end

  describe "tags" do
    it "shows the way on the new and edit screens" do
      tag = create(:tag, name: "Casamento")
      list = [ "Seção Tags", admin_tags_path ]

      expect_crumbs new_admin_tag_path, list, [ "Você está aqui Nova tag", nil ]
      expect_crumbs edit_admin_tag_path(tag), list, [ "Você está aqui · Tag Casamento", nil ]
    end

    it "keeps the saved name after an invalid update" do
      tag = create(:tag, name: "Casamento")

      patch admin_tag_path(tag), params: { tag: { name: "" } }

      expect(breadcrumbs.last).to eq([ "Você está aqui · Tag Casamento", nil ])
    end
  end

  describe "ingredient categories" do
    it "shows the way on the new and edit screens" do
      category = create(:ingredient_category, name: "Laticínios")
      list = [ "Seção Categorias de ingredientes", admin_ingredient_categories_path ]

      expect_crumbs new_admin_ingredient_category_path,
                    list, [ "Você está aqui Nova categoria de ingrediente", nil ]
      expect_crumbs edit_admin_ingredient_category_path(category),
                    list, [ "Você está aqui · Categoria Laticínios", nil ]
    end

    it "keeps the saved name after an invalid update" do
      category = create(:ingredient_category, name: "Laticínios")

      patch admin_ingredient_category_path(category), params: { ingredient_category: { name: "" } }

      expect(breadcrumbs.last).to eq([ "Você está aqui · Categoria Laticínios", nil ])
    end
  end

  describe "recipe categories" do
    it "shows the way on the new and edit screens" do
      category = create(:recipe_category, name: "Massas")
      list = [ "Seção Categorias de receitas", admin_recipe_categories_path ]

      expect_crumbs new_admin_recipe_category_path, list, [ "Você está aqui Nova categoria de receita", nil ]
      expect_crumbs edit_admin_recipe_category_path(category), list, [ "Você está aqui · Categoria Massas", nil ]
    end
  end

  describe "banner slides" do
    it "shows the way on the new and edit screens" do
      slide = create(:banner_slide, title: "Natal")
      list = [ "Seção Banners do site", admin_banner_slides_path ]

      expect_crumbs new_admin_banner_slide_path, list, [ "Você está aqui Novo slide", nil ]
      expect_crumbs edit_admin_banner_slide_path(slide), list, [ "Você está aqui · Slide Natal", nil ]
    end

    it "keeps the saved title after an invalid update" do
      slide = create(:banner_slide, title: "Natal")

      patch admin_banner_slide_path(slide), params: { banner_slide: { title: "" } }

      expect(breadcrumbs.last).to eq([ "Você está aqui · Slide Natal", nil ])
    end
  end

  describe "orders" do
    let(:list) { [ "Seção Encomendas", admin_orders_path ] }

    it "shows the way to an order and on to its shopping list" do
      order = create(:order)

      expect_crumbs admin_order_path(order), list, [ "Você está aqui · Encomenda ##{order.id}", nil ]
      expect_crumbs admin_order_shopping_list_path(order),
                    list, [ "Encomenda ##{order.id}", admin_order_path(order) ],
                    [ "Você está aqui Lista de compras", nil ]
    end

    it "starts a new order from the list" do
      expect_crumbs new_admin_order_path, list, [ "Você está aqui Nova encomenda", nil ]
    end

    it "goes back to the calendar day a new order was started from" do
      expect_crumbs new_admin_order_path(event_date: "2026-12-05"),
                    [ "Seção Calendário", admin_calendar_path(date: "2026-12-05") ],
                    [ "Você está aqui Nova encomenda", nil ]
    end
  end

  describe "inquiries" do
    it "shows the way to a request" do
      inquiry = create(:inquiry, name: "Ana Souza")

      expect_crumbs admin_inquiry_path(inquiry),
                    [ "Seção Pedidos de orçamento", admin_inquiries_path ],
                    [ "Você está aqui · Pedido Ana Souza", nil ]
    end
  end
end
