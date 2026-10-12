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

    it "does not offer archived products to add" do
      create(:product, name: "Bolo Arquivado", archived_at: Time.current)

      get admin_order_path(order)

      expect(response.body).not_to include("Bolo Arquivado")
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

    it "records the weight of a product sold by the kg, priced per kg" do
      cake = create(:product, :by_weight, price: "100.00")

      post admin_order_items_path(order), params: { order_item: { product_id: cake.id, quantity: 1, weight: "2" } }

      expect(order.items.sole).to have_attributes(weight: BigDecimal("2"), unit: "kg", subtotal: BigDecimal("200"))
    end

    it "requires the weight for a product sold by the kg" do
      cake = create(:product, :by_weight)

      expect {
        post admin_order_items_path(order), params: { order_item: { product_id: cake.id, quantity: 1 } }
      }.not_to change(OrderItem, :count)

      expect(response.body).to include("o produto é vendido por kg")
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

  describe "stale cost notice" do
    let(:calculated_at) { 1.hour.ago }
    let(:order) { create(:order, cost_calculated_at: calculated_at, items_changed_at: 2.hours.ago) }

    it "is not shown while the items match the calculation" do
      get admin_order_path(order)

      expect(response.body).not_to include("Itens alterados desde o último cálculo")
    end

    it "is shown on the order after an item is added" do
      product = create(:product)
      post admin_order_items_path(order), params: { order_item: { product_id: product.id, quantity: 1 } }

      get admin_order_path(order)

      expect(response.body).to include("Itens alterados desde o último cálculo")
      expect(response.body).to include(I18n.l(calculated_at, format: :default))
    end

    it "is shown on the order and the shopping list after an item is removed" do
      item = create(:order_item, order: order)
      order.update!(cost_calculated_at: Time.current, items_changed_at: 1.hour.ago)

      delete admin_order_item_path(order, item)
      get admin_order_path(order)
      expect(response.body).to include("Itens alterados desde o último cálculo")

      get admin_order_shopping_list_path(order)
      expect(response.body).to include("Itens alterados desde o último cálculo")
      expect(response.body).to include(%(href="#{admin_order_path(order, anchor: "calculo-de-custos")}"))
    end
  end
end
