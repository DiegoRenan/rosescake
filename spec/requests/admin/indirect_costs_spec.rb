require "rails_helper"

RSpec.describe "Admin::IndirectCosts" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/indirect_costs" do
    it "lists costs with their kind" do
      create(:indirect_cost, name: "Gás", kind: "per_order", value: "30.00")
      create(:indirect_cost, name: "Taxa de cartão", kind: "percentage_of_price", value: "5.00")

      get admin_indirect_costs_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Gás", "R$ 30,00")
      expect(response.body).to include("% sobre o preço de venda")
    end
  end

  describe "POST /admin/indirect_costs" do
    it "creates an indirect cost" do
      expect {
        post admin_indirect_costs_path, params: {
          indirect_cost: { name: "Gás", kind: "per_order", value: "30.00", active: true }
        }
      }.to change(IndirectCost, :count).by(1)

      expect(response).to redirect_to(admin_indirect_costs_path)
    end

    it "re-renders with errors for a percentage above 100" do
      expect {
        post admin_indirect_costs_path, params: {
          indirect_cost: { name: "Imposto", kind: "percentage_of_price", value: "150" }
        }
      }.not_to change(IndirectCost, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "PATCH /admin/indirect_costs/:id" do
    it "updates an indirect cost" do
      indirect_cost = create(:indirect_cost)

      patch admin_indirect_cost_path(indirect_cost), params: { indirect_cost: { value: "45.00" } }

      expect(response).to redirect_to(admin_indirect_costs_path)
      expect(indirect_cost.reload.value).to eq(BigDecimal("45.00"))
    end
  end

  describe "DELETE /admin/indirect_costs/:id" do
    it "removes an indirect cost" do
      indirect_cost = create(:indirect_cost)

      expect { delete admin_indirect_cost_path(indirect_cost) }.to change(IndirectCost, :count).by(-1)
    end
  end
end
