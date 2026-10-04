require "rails_helper"

RSpec.describe "Admin::Orders" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/orders" do
    it "shows only the requested status" do
      create(:order, status: "pending", user: create(:user, email: "pendente@example.com"))
      create(:order, status: "confirmed", user: create(:user, email: "confirmada@example.com"))

      get admin_orders_path(status: "pending")

      expect(response.body).to include("pendente@example.com")
      expect(response.body).not_to include("confirmada@example.com")
    end

    it "says so when no order has that status" do
      create(:order, status: "confirmed")

      get admin_orders_path(status: "pending")

      expect(response.body).to include("Nenhuma encomenda com esse status.")
    end
  end
end
