require "rails_helper"

RSpec.describe "Admin navigation" do
  before { sign_in create(:admin_user) }

  def links_in(html, selector)
    Nokogiri::HTML(html).css("#{selector} a").map { |link| link["href"] }
  end

  it "offers on the phone menu every link the sidebar has" do
    get admin_root_path

    mobile = links_in(response.body, "#admin-mobile-nav nav")
    sidebar = links_in(response.body, "aside:not(#admin-mobile-nav) nav")

    expect(mobile).to include(admin_purchases_path, admin_recipes_path, edit_admin_site_settings_path)
    expect(mobile).to eq(sidebar)
  end

  it "wires the menu button to the drawer it opens" do
    get admin_recipes_path

    button = Nokogiri::HTML(response.body).at_css("button[aria-controls='admin-mobile-nav']")
    expect(button["aria-expanded"]).to eq("false")
    expect(button["aria-label"]).to eq("Abrir menu")
  end

  it "marks the current page in the menu" do
    get admin_purchases_path

    current = Nokogiri::HTML(response.body).css("#admin-mobile-nav a[aria-current='page']")
    expect(current.map { |link| link["href"] }).to eq([ admin_purchases_path ])
  end

  it "calls the contact requests by their name" do
    get admin_root_path

    link = Nokogiri::HTML(response.body).at_css("aside nav a[href='#{admin_inquiries_path}']")
    expect(link.text.strip).to eq("Pedidos de orçamento")
  end

  describe "highlighting the section of an inner screen" do
    def current_links
      Nokogiri::HTML(response.body).css("#admin-mobile-nav a[aria-current='page']").map { |link| link["href"] }
    end

    it "lights Produtos on a product's own screen" do
      get admin_product_path(create(:product))

      expect(current_links).to eq([ admin_products_path ])
    end

    it "lights Receitas while editing a recipe" do
      get edit_admin_recipe_path(create(:recipe))

      expect(current_links).to eq([ admin_recipes_path ])
    end

    it "lights only the dashboard on the dashboard" do
      get admin_root_path

      expect(current_links).to eq([ admin_root_path ])
    end

    it "lights Configurações on the settings screen" do
      get edit_admin_site_settings_path

      expect(current_links).to eq([ edit_admin_site_settings_path ])
    end
  end
end
