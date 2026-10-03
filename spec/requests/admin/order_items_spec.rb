require "rails_helper"

RSpec.describe "Admin::OrderItems" do
  before { sign_in create(:admin_user) }

  let(:order) { create(:order) }

  describe "GET /admin/orders/:id" do
    it "flags an order created before structured items existed" do
      get admin_order_path(order)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Encomenda sem itens estruturados")
    end

    it "lists the items once they exist" do
      create(:order_item, order: order, product_name: "Bolo de Cenoura", unit_price: "59.90", quantity: 2)

      get admin_order_path(order)

      expect(response.body).to include("Bolo de Cenoura")
      expect(response.body).to include("R$ 119,80")
    end
  end

  describe "POST /admin/orders/:order_id/items" do
    it "backfills an item from a product, snapshotting its price" do
      product = create(:product, name: "Bolo de Cenoura", price: "59.90")

      expect {
        post admin_order_items_path(order), params: { order_item: { product_id: product.id, quantity: 2 } }
      }.to change(OrderItem, :count).by(1)

      item = order.items.sole
      expect(item.product_name).to eq("Bolo de Cenoura")
      expect(item.unit_price).to eq(BigDecimal("59.90"))
      expect(response).to redirect_to(admin_order_path(order))
    end

    it "does not create a line without a product" do
      expect {
        post admin_order_items_path(order), params: { order_item: { product_id: "", quantity: 1 } }
      }.not_to change(OrderItem, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Produto não pode ficar em branco")
    end

    it "keeps what was typed when the line does not save" do
      product = create(:product)

      post admin_order_items_path(order), params: { order_item: { product_id: product.id, quantity: 0 } }

      form = Nokogiri::HTML(response.body).at_css("form[action='#{admin_order_items_path(order)}']")
      expect(response).to have_http_status(:unprocessable_entity)
      expect(form.at_css("select[name='order_item[product_id]'] option[selected]")["value"]).to eq(product.id.to_s)
      expect(form.at_css("input[name='order_item[quantity]']")["value"]).to eq("0")
    end
  end

  describe "DELETE /admin/orders/:order_id/items/:id" do
    it "removes the item" do
      item = create(:order_item, order: order)

      expect { delete admin_order_item_path(order, item) }.to change(OrderItem, :count).by(-1)
    end
  end
end
