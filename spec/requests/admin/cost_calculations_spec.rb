require "rails_helper"

RSpec.describe "Admin::CostCalculations" do
  before { sign_in create(:admin_user) }

  def costed_order(people_count: nil)
    ingredient = create(:ingredient, name: "Picanha", base_unit: "kg")
    create(:purchase, ingredient: ingredient, quantity: 12, unit: "kg", amount_paid: "720.00")
    product = create(:product)
    create(:product_component, product: product, component: ingredient, quantity: 1, unit: "kg")

    order = create(:order, people_count: people_count)
    create(:order_item, order: order, product: product, quantity: 1)
    order
  end

  describe "POST /admin/orders/:order_id/cost_calculation" do
    it "stores the calculation on the order" do
      order = costed_order

      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 50, pricing_mode: "margin", pricing_value: "40" }
      }

      expect(response).to redirect_to(admin_order_path(order))
      order.reload
      expect(order).to be_cost_calculated
      expect(order.people_count).to eq(50)
      expect(order.ingredient_cost).to eq(BigDecimal("60"))
      expect(order.suggested_price).to eq(BigDecimal("100"))
      expect(order.cost_breakdown["ingredients"]).to be_present
    end

    it "clears the stale-cost notice left by an item added after the last calculation" do
      order = costed_order
      order.update!(cost_calculated_at: 1.hour.ago)
      create(:order_item, order: order, product: order.items.first.product, quantity: 2)

      post admin_order_cost_calculation_path(order), params: {
        order: { pricing_mode: "margin", pricing_value: "40" }
      }
      follow_redirect!

      expect(order.reload).not_to be_cost_stale
      expect(order.ingredient_cost).to eq(BigDecimal("180"))
      expect(response.body).not_to include("Itens alterados desde o último cálculo")
    end

    it "renders the breakdown on the order page" do
      order = costed_order
      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 10, pricing_mode: "margin", pricing_value: "40" }
      }

      get admin_order_path(order)

      expect(response.body).to include("Detalhamento do custo")
      expect(response.body).to include("Picanha")
    end

    it "turns a pricing error into an alert instead of a 500" do
      order = costed_order

      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 10, pricing_mode: "margin", pricing_value: "100" }
      }

      expect(response).to redirect_to(admin_order_path(order))
      expect(flash[:alert]).to include("Não foi possível calcular")
      expect(order.reload).not_to be_cost_calculated
    end

    it "does not crash on an order with no items" do
      order = create(:order)

      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 10, pricing_mode: "margin", pricing_value: "40" }
      }

      expect(response).to redirect_to(admin_order_path(order))
      expect(order.reload.ingredient_cost).to eq(0)
    end

    it "rejects an invalid headcount" do
      order = costed_order

      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 0, pricing_mode: "margin", pricing_value: "40" }
      }

      expect(flash[:alert]).to be_present
      expect(order.reload).not_to be_cost_calculated
    end
  end

  describe "GET /admin/orders/:order_id/shopping_list" do
    it "lists the ingredients to buy" do
      order = costed_order
      post admin_order_cost_calculation_path(order), params: {
        order: { people_count: 10, pricing_mode: "margin", pricing_value: "40" }
      }

      get admin_order_shopping_list_path(order)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Picanha")
      expect(response.body).to include("R$ 60,00")
    end

    it "works before any calculation has been stored" do
      order = costed_order

      get admin_order_shopping_list_path(order)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Picanha")
    end
  end
end
