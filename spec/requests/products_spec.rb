require "rails_helper"

RSpec.describe "Products" do
  describe "GET /products" do
    it "renders the index successfully" do
      create(:product)

      get products_path

      expect(response).to have_http_status(:success)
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
  end
end
