require "rails_helper"

RSpec.describe "Admin::Products" do
  before { sign_in create(:admin_user) }

  describe "POST /admin/products" do
    it "creates a product" do
      category = create(:category)

      expect {
        post admin_products_path, params: {
          product: {
            name: "Bolo de Cenoura", price: "59.90", min_quantity: 1,
            unit: "unidade", position: 0, active: true, category_id: category.id
          }
        }
      }.to change(Product, :count).by(1)

      expect(response).to redirect_to(admin_products_path)
    end
  end

  describe "PATCH /admin/products/:id" do
    it "updates a product" do
      product = create(:product)

      patch admin_product_path(product), params: { product: { name: "Novo nome" } }

      expect(response).to redirect_to(admin_products_path)
      expect(product.reload.name).to eq("Novo nome")
    end
  end

  describe "DELETE /admin/products/:id" do
    it "removes a product" do
      product = create(:product)

      expect {
        delete admin_product_path(product)
      }.to change(Product, :count).by(-1)
    end
  end
end
