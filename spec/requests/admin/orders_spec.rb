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

  describe "PATCH /admin/orders/:id" do
    it "marks an order as delivered" do
      order = create(:order, status: "confirmed")

      patch admin_order_path(order), params: { order: { status: "completed" } }

      expect(order.reload.status).to eq("completed")
      expect(response).to redirect_to(admin_order_path(order))
    end
  end

  describe "status buttons" do
    it "offers one button per status, each saving it, with the current one pressed" do
      order = create(:order, status: "confirmed")

      get admin_order_path(order)

      buttons = Nokogiri::HTML(response.body).css("section[aria-labelledby=order-status] form")
      expect(buttons.map { |form| form.at_css("button").text.squish.delete_suffix(" ✓ atual") })
        .to eq(%w[Pendente Contatado Confirmado Concluído Cancelado])
      expect(buttons.map { |form| form.at_css("input[name='order[status]']")["value"] }).to eq(Order::STATUSES)
      expect(buttons).to all(satisfy { |form| form["action"] == admin_order_path(order) })

      current = buttons.find { |form| form.at_css("button[aria-pressed=true]") }
      expect(current.at_css("input[name='order[status]']")["value"]).to eq("confirmed")
      expect(current.at_css("button")).to have_attribute("disabled")
    end

    it "asks before cancelling" do
      get admin_order_path(create(:order))

      cancel = Nokogiri::HTML(response.body).at_css("form:has(input[name='order[status]'][value=cancelled])")
      expect(cancel["data-turbo-confirm"]).to eq("Cancelar esta encomenda?")
    end
  end
end
