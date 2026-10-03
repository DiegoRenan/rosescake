require "rails_helper"

RSpec.describe "Admin::Dashboard" do
  before { sign_in create(:admin_user) }

  describe "the costing attention panel" do
    it "counts products that need attention" do
      create(:product, :review)
      create(:product, :review)
      create(:product, :incomplete)

      get admin_root_path

      expect(response.body).to include("2 produtos em revisão")
      expect(response.body).to include("1 produto incompleto")
    end

    it "counts recipes that need attention" do
      create(:recipe, :incomplete)
      create(:recipe, :review)

      get admin_root_path

      expect(response.body).to include("1 receita incompleta")
      expect(response.body).to include("1 receita em revisão")
    end

    it "leaves out a status with nothing in it" do
      create(:product, :review)

      get admin_root_path

      expect(response.body).not_to include("produto incompleto")
      expect(response.body).not_to include("produtos incompletos")
    end

    it "ignores records whose costing is complete" do
      create(:product)
      create(:recipe)

      get admin_root_path

      expect(response.body).to include("Todo o custeio está em dia")
    end

    it "links each row to the matching filtered index" do
      create(:product, :review)
      create(:recipe, :incomplete)

      get admin_root_path

      expect(response.body).to include(admin_products_path(status: "review"))
      expect(response.body).to include(admin_recipes_path(status: "incomplete"))
    end

    # The panel is about costing maturity, not shop visibility: a deactivated
    # product with a trustworthy cost is not something to act on here.
    it "does not count a product merely because it is inactive" do
      create(:product, active: false)

      get admin_root_path

      expect(response.body).to include("Todo o custeio está em dia")
    end

    it "counts an inactive product whose costing does need attention" do
      create(:product, :review, active: false)

      get admin_root_path

      expect(response.body).to include("1 produto em revisão")
    end
  end

  describe "what is waiting" do
    it "counts only the pending contact requests and links to them" do
      create(:inquiry, status: "pending")
      create(:inquiry, status: "contacted")
      create(:inquiry, status: "confirmed")

      get admin_root_path

      card = Nokogiri::HTML(response.body).at_css("a[href='#{admin_inquiries_path(status: "pending")}']")
      expect(card.text).to include("Pedidos de orçamento pendentes")
      expect(card.text).to include("1")
    end

    it "links the pending orders notice to the filtered list" do
      create(:order, status: "pending")

      get admin_root_path

      notice = Nokogiri::HTML(response.body).at_css("a[href='#{admin_orders_path(status: "pending")}']")
      expect(notice.text).to include("1 encomenda pendente")
    end

    it "offers shortcuts to the most frequent entries" do
      get admin_root_path

      expect(response.body).to include(new_admin_purchase_path, new_admin_recipe_path)
    end
  end
end
