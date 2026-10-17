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

    it "shows the customer's name with links to call or message them" do
      create(:order, customer_name: "Ana Souza", customer_phone: "(11) 98765-4321")

      get admin_orders_path

      expect(response.body).to include("Ana Souza")
      expect(response.body).to include('href="tel:11987654321"', 'href="https://wa.me/5511987654321"')
    end

    it "offers a tab for each status" do
      get admin_orders_path

      expect(response.body).to include(
        %(href="#{admin_orders_path}"),
        %(href="#{admin_orders_path(status: "pending")}"),
        %(href="#{admin_orders_path(status: "cancelled")}")
      )
    end

    it "lists only the open orders without an event date, from the calendar" do
      create(:order, status: "pending", event_date: nil, user: create(:user, email: "semdata@example.com"))
      create(:order, status: "pending", event_date: Date.current, user: create(:user, email: "comdata@example.com"))
      create(:order, status: "confirmed", event_date: nil, user: create(:user, email: "confirmada@example.com"))

      get admin_orders_path(undated: 1)

      expect(response.body).to include("semdata@example.com", "sem data do evento")
      expect(response.body).not_to include("comdata@example.com", "confirmada@example.com")
    end

    it "says so when no order has that status" do
      create(:order, status: "confirmed")

      get admin_orders_path(status: "pending")

      expect(response.body).to include("Nenhuma encomenda com esse status.")
    end
  end

  describe "GET /admin/orders/:id" do
    it "shows the customer's name, e-mail and phone" do
      order = create(:order, customer_name: "Ana Souza", customer_phone: "(11) 98765-4321",
                             user: create(:user, email: "ana@example.com"))

      get admin_order_path(order)

      expect(response.body).to include("Ana Souza", "mailto:ana@example.com", "Conversar no WhatsApp")
    end

    it "leaves the phone out when the customer gave none" do
      order = create(:order, customer_phone: nil)

      get admin_order_path(order)

      expect(response.body).not_to include("tel:", "WhatsApp")
    end
  end
end
