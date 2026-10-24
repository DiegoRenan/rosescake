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

  describe "manual orders" do
    let(:valid_params) do
      { order: { customer_name: "Ana Souza", customer_phone: "(11) 98765-4321", event_date: "2026-11-15",
                 status: "confirmed", message: "Bolo de cenoura" } }
    end

    it "opens the form with the event date from the calendar" do
      get new_admin_order_path(event_date: "2026-11-15")

      expect(response).to have_http_status(:success)
      expect(response.body).to include('value="2026-11-15"')
    end

    it "creates an order with no account and no address, then goes to add its items" do
      expect { post admin_orders_path, params: valid_params }.to change(Order, :count).by(1)

      order = Order.last
      expect(response).to redirect_to(admin_order_path(order))
      expect(order).to have_attributes(user: nil, customer_name: "Ana Souza", status: "confirmed",
                                       event_date: Date.new(2026, 11, 15))
      expect(order).to be_manual
    end

    it "adds the chosen products as items, copying their price, and totals them" do
      cake = create(:product, name: "Bolo de Cenoura", price: 80)
      brigadeiro = create(:product, name: "Brigadeiro", price: 3)

      post admin_orders_path, params: valid_params.merge(items: {
        "0" => { product_id: cake.id, quantity: 1 },
        "1" => { product_id: brigadeiro.id, quantity: 50 },
        "2" => { product_id: "", quantity: 1 }
      })

      order = Order.last
      expect(order.items.map { |item| [ item.product_name, item.quantity, item.unit_price ] })
        .to eq([ [ "Bolo de Cenoura", 1, 80 ], [ "Brigadeiro", 50, 3 ] ])
      expect(order.total).to eq(230)
    end

    it "keeps the typed lines and says why when a product sold by the kg has no weight" do
      by_kg = create(:product, name: "Bolo Festa", price: 100, unit: "kg")
      allow_any_instance_of(Product).to receive(:by_weight?).and_return(true)

      expect {
        post admin_orders_path, params: valid_params.merge(items: { "0" => { product_id: by_kg.id, quantity: 1 } })
      }.not_to change(Order, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Bolo Festa")
    end

    it "offers the catalogue in a searchable picker" do
      create(:product, name: "Bolo de Cenoura")

      get new_admin_order_path

      expect(response.body).to include('data-controller="combobox"', "Bolo de Cenoura", 'name="items[0][product_id]"')
    end

    it "needs the customer's name" do
      expect { post admin_orders_path, params: { order: valid_params[:order].merge(customer_name: "") } }
        .not_to change(Order, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "shows a manual order on the order page and the calendar without an e-mail" do
      post admin_orders_path, params: valid_params
      follow_redirect!
      expect(response.body).to include("Ana Souza")

      get admin_calendar_path(month: "2026-11")
      expect(response.body).to include("Ana Souza")
    end

    it "keeps a manual order's total equal to its items" do
      post admin_orders_path, params: valid_params
      order = Order.last
      product = create(:product, price: 30)

      post admin_order_items_path(order), params: { order_item: { product_id: product.id, quantity: 2 } }

      expect(order.reload.total).to eq(60)
    end
  end
end
