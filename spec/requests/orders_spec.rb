require "rails_helper"

RSpec.describe "Orders" do
  let(:order_params) do
    { order: { customer_name: "Ana Souza", customer_phone: "(11) 98765-4321",
                 delivery_zip: "01310-100", delivery_street: "Avenida Paulista", delivery_number: "1000",
                 delivery_complement: "Apto 42", delivery_neighborhood: "Bela Vista",
                 delivery_city: "São Paulo", delivery_state: "SP", message: "Para uma festa", event_date: "2026-07-15" } }
  end

  def add_to_cart(product)
    post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }
  end

  describe "GET /orders/new" do
    it "redirects an anonymous visitor to the sign in page" do
      get new_order_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "tells a visitor sent to sign in that it is to finish the order" do
      get new_order_path
      follow_redirect!
      expect(response.body).to include("Entre para finalizar sua encomenda")

      get new_user_registration_path
      expect(response.body).to include("confirme o e-mail e entre para finalizar sua encomenda")
    end

    it "does not talk about an order on a plain sign in" do
      get new_user_session_path
      expect(response.body).not_to include("finalizar sua encomenda")
    end

    it "does not let an unconfirmed user reach the order form" do
      sign_in create(:user, :unconfirmed)
      get new_order_path
      # Confirmable keeps unconfirmed users unauthenticated, so Devise bounces
      # them to the sign in page before the order form renders.
      expect(response).to redirect_to(new_user_session_path)
    end

    it "renders the form and the summary for a confirmed user with items" do
      sign_in create(:user)
      add_to_cart(create(:product, name: "Bolo de Morango"))
      get new_order_path
      expect(response).to have_http_status(:success)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("form#checkout")).to be_present
      expect(page.at_css("aside[aria-labelledby=checkout-summary]").text).to include("Bolo de Morango")
    end

    it "points an empty cart to the menu instead of showing the form" do
      sign_in create(:user)
      get new_order_path
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("form#checkout")).to be_nil
      expect(page.text).to include("Seu carrinho está vazio")
      expect(page.at_css("a[href='#{products_path}']")).to be_present
    end

    it "shows a known address as a card and the fields closed" do
      user = create(:user)
      create(:address, user: user)
      sign_in user
      add_to_cart(create(:product))
      get new_order_path
      details = Nokogiri::HTML(response.body).at_css("form#checkout details:has(input[name='order[delivery_zip]'])")
      expect(details["open"]).to be_nil
      expect(details.at_css("summary").text.squish).to include("Entregar em", "Avenida Paulista, 1000", "Alterar")
    end

    it "opens the address fields when there is no address yet" do
      sign_in create(:user)
      add_to_cart(create(:product))
      get new_order_path
      details = Nokogiri::HTML(response.body).at_css("form#checkout details:has(input[name='order[delivery_zip]'])")
      expect(details["open"]).not_to be_nil
    end

    it "fills in the name and phone from the account" do
      sign_in create(:user, name: "Ana Souza", phone: "(11) 98765-4321")

      add_to_cart(create(:product))
      get new_order_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("input[name='order[customer_name]']")["value"]).to eq("Ana Souza")
      expect(form.at_css("input[name='order[customer_phone]']")["value"]).to eq("(11) 98765-4321")
    end

    it "falls back to the last order for an account without a name or phone" do
      user = create(:user)
      user.update_columns(name: nil, phone: nil)
      create(:order, user: user, customer_name: "Ana Souza", customer_phone: "(11) 98765-4321",
                     delivery_street: "Rua das Flores")
      sign_in user

      add_to_cart(create(:product))
      get new_order_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("input[name='order[customer_name]']")["value"]).to eq("Ana Souza")
      expect(form.at_css("input[name='order[customer_phone]']")["value"]).to eq("(11) 98765-4321")
      expect(form.at_css("input[name='order[delivery_street]']")["value"]).to eq("Rua das Flores")
    end

    it "fills in the address from the account's default before the last order's" do
      user = create(:user)
      create(:address, user: user, street: "Avenida Paulista", city: "São Paulo")
      create(:order, user: user, delivery_street: "Rua das Flores")
      sign_in user

      add_to_cart(create(:product))
      get new_order_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("input[name='order[delivery_street]']")["value"]).to eq("Avenida Paulista")
      expect(form.at_css("input[name='order[delivery_city]']")["value"]).to eq("São Paulo")
      expect(form.at_css("input[type=checkbox][name='order[save_address]']")["checked"]).to be_nil
    end

    it "offers the saved addresses to pick from when there are several" do
      user = create(:user)
      create(:address, user: user, street: "Avenida Paulista")
      create(:address, user: user, street: "Rua Augusta")
      sign_in user

      add_to_cart(create(:product))
      get new_order_path

      options = Nokogiri::HTML(response.body).css("#saved_address option").map(&:text).map(&:squish)
      expect(options).to include("Avenida Paulista, 1000 — Bela Vista (padrão)", "Rua Augusta, 1000 — Bela Vista")
    end

    it "offers to save the address when the account has no default yet" do
      sign_in create(:user)

      add_to_cart(create(:product))
      get new_order_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("input[type=checkbox][name='order[save_address]']")["checked"]).to eq("checked")
    end
  end

  describe "POST /orders" do
    context "as a confirmed user with items in the cart" do
      it "creates an order tied to the user and clears the cart" do
        user = create(:user)
        sign_in user
        product = create(:product)
        add_to_cart(product)

        expect {
          post orders_path, params: order_params
        }.to change(user.orders, :count).by(1)

        order = user.orders.last
        expect(order.cart_summary).to include(product.name)
        expect(order.customer_name).to eq("Ana Souza")
        expect(order.customer_phone).to eq("(11) 98765-4321")
        expect(order.delivery_zip).to eq("01310100")
        expect(order.delivery_complement).to eq("Apto 42")
        expect(user.reload.phone).to eq("(11) 98765-4321")
        expect(response).to redirect_to(orders_path)

        follow_redirect!
        expect(response.body).to include("Sua encomenda foi enviada")
      end

      it "records the weight of a cake sold by the kg" do
        user = create(:user)
        sign_in user
        cake = create(:product, :by_weight, price: "100.00")
        post cart_items_path, params: { product_id: cake.id, weight: "2.5", weight_acknowledged: "1" }

        post orders_path, params: order_params

        order = user.orders.last
        expect(order.items.sole).to have_attributes(weight: BigDecimal("2.5"), unit: "kg", unit_price: BigDecimal("100"))
        expect(order.total).to eq(BigDecimal("250"))
        expect(order.cart_summary).to include("(2,5 kg)")
      end

      it "records structured items matching the cart" do
        user = create(:user)
        sign_in user
        product = create(:product)
        add_to_cart(product)

        post orders_path, params: order_params

        item = user.orders.last.items.sole
        expect(item.product).to eq(product)
        expect(item.product_name).to eq(product.name)
        expect(item.unit_price).to eq(product.price)
        expect(item.quantity).to eq(product.min_quantity)
      end
    end

    context "when a product became unavailable while in the cart" do
      it "creates the order with only the remaining items" do
        user = create(:user)
        sign_in user
        gone = create(:product)
        kept = create(:product)
        add_to_cart(gone)
        add_to_cart(kept)
        gone.update!(active: false)

        expect {
          post orders_path, params: order_params
        }.to change(user.orders, :count).by(1)

        order = user.orders.last
        expect(order.items.map(&:product)).to contain_exactly(kept)
        expect(order.items.map(&:product_name)).not_to include(gone.name)
      end

      it "keeps the order total consistent with its remaining items" do
        user = create(:user)
        sign_in user
        gone = create(:product)
        kept = create(:product)
        add_to_cart(gone)
        add_to_cart(kept)
        gone.update!(active: false)

        post orders_path, params: order_params

        order = user.orders.last
        expect(order.total).to eq(order.items.sum(&:subtotal))
      end

      it "tells the customer which product was removed" do
        sign_in create(:user)
        gone = create(:product)
        kept = create(:product)
        add_to_cart(gone)
        add_to_cart(kept)
        gone.update!(active: false)

        post orders_path, params: order_params
        follow_redirect!

        expect(response.body).to include(gone.name)
        expect(response.body).to include("não está mais disponível")
      end

      it "does not create an order when the pruning empties the cart" do
        sign_in create(:user)
        gone = create(:product)
        add_to_cart(gone)
        gone.update!(active: false)

        expect {
          post orders_path, params: order_params
        }.not_to change(Order, :count)

        expect(response).to redirect_to(products_path)
        follow_redirect!
        expect(response.body).to include(gone.name)
      end

      it "drops the item from the summary on the order form" do
        sign_in create(:user)
        gone = create(:product)
        kept = create(:product)
        add_to_cart(gone)
        add_to_cart(kept)
        gone.update!(active: false)

        get new_order_path

        expect(response.body).not_to include(gone.name)
        expect(response.body).to include(kept.name)
      end

      it "leaves the happy path untouched when everything is still active" do
        sign_in create(:user)
        product = create(:product)
        add_to_cart(product)

        post orders_path, params: order_params
        follow_redirect!

        expect(response.body).to include("Sua encomenda foi enviada")
        expect(response.body).not_to include("não está mais disponível")
        expect(response.body).not_to include("não estão mais disponíveis")
      end
    end

    context "without a name" do
      it "re-renders the form with the error and keeps the cart" do
        sign_in create(:user)
        add_to_cart(create(:product))

        expect {
          post orders_path, params: { order: { customer_name: "", customer_phone: "" } }
        }.not_to change(Order, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Nome não pode ficar em branco")
      end
    end

    context "without a delivery address" do
      it "re-renders the form with the error" do
        sign_in create(:user)
        add_to_cart(create(:product))

        expect {
          post orders_path, params: { order: order_params[:order].merge(delivery_street: "") }
        }.not_to change(Order, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Endereço não pode ficar em branco")
      end
    end

    context "with an empty cart" do
      it "does not create an order" do
        sign_in create(:user)

        expect {
          post orders_path, params: order_params
        }.not_to change(Order, :count)

        expect(response).to redirect_to(products_path)
      end
    end

    context "as an unconfirmed user" do
      it "is blocked from ordering" do
        sign_in create(:user, :unconfirmed)

        expect {
          post orders_path, params: order_params
        }.not_to change(Order, :count)

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "GET /orders" do
    it "lists only the current user's orders" do
      user = create(:user)
      own = create(:order, user: user)
      other = create(:order)
      sign_in user

      get orders_path

      expect(response.body).to include(%(href="#{order_path(own)}"))
      expect(response.body).not_to include(%(href="#{order_path(other)}"))
    end

    it "shows what was ordered and what the status means" do
      user = create(:user)
      order = create(:order, user: user, status: "confirmed", event_date: Date.new(2026, 10, 24))
      create(:order_item, order: order, product_name: "Bolo de Morango", quantity: 2)
      create(:order_item, order: order, product_name: "Bolo de Abacaxi", weight: 1.5, position: 1)
      sign_in user

      get orders_path

      card = Nokogiri::HTML(response.body).at_css("article:has(a[href='#{order_path(order)}'])").text.squish
      expect(card).to include("Confirmada para 24 de outubro de 2026", "2x Bolo de Morango", "1x Bolo de Abacaxi · 1,5 kg")
    end

    it "heads each card with the dates, total, address and number" do
      user = create(:user)
      order = create(:order, user: user, total: "150.00", event_date: Date.new(2026, 10, 24),
                             delivery_street: "Rua Augusta", delivery_number: "500", delivery_neighborhood: "Consolação")
      sign_in user

      get orders_path

      header = Nokogiri::HTML(response.body).at_css("article:has(a[href='#{order_path(order)}']) dl").text.squish
      expect(header).to include("Evento 24/10/2026", "Total R$ 150,00",
                                "Entregar em Rua Augusta, 500 — Consolação", "Encomenda Nº #{order.id}")
    end

    it "offers to order again from the list, except for orders without items" do
      user = create(:user)
      with_items = create(:order, user: user)
      create(:order_item, order: with_items)
      without_items = create(:order, user: user)
      sign_in user

      get orders_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("article:has(a[href='#{order_path(with_items)}']) form[action='#{order_repeat_path(with_items)}'] button").text)
        .to eq("Pedir de novo")
      expect(page.at_css("article:has(a[href='#{order_path(without_items)}']) form")).to be_nil
    end

    describe "tabs" do
      let(:user) { create(:user) }
      let!(:upcoming) { create(:order, user: user, event_date: Date.current + 7, customer_name: "Futura") }
      let!(:undated) { create(:order, user: user, event_date: nil, customer_name: "Sem data") }
      let!(:happened) { create(:order, user: user, event_date: Date.current - 7, customer_name: "Passada") }
      let!(:cancelled) { create(:order, user: user, status: "cancelled", event_date: Date.current + 7, customer_name: "Cancelada") }

      before { sign_in user }

      def listed
        Nokogiri::HTML(response.body).css("article a[href^='/orders/']").map { |a| a["href"] }
      end

      it "lists every order without a tab, with the count on each tab" do
        get orders_path

        expect(listed).to contain_exactly(*[ upcoming, undated, happened, cancelled ].map { |o| order_path(o) })
        tabs = Nokogiri::HTML(response.body).css("nav[aria-label='Filtrar encomendas'] a").map { |a| a.text.squish }
        expect(tabs).to eq([ "Todas", "Em andamento (2)", "Anteriores (2)" ])
      end

      it "keeps the ones still to happen under Em andamento" do
        get orders_path(tab: "in_progress")

        expect(listed).to contain_exactly(order_path(upcoming), order_path(undated))
      end

      it "keeps the cancelled and the past under Anteriores" do
        get orders_path(tab: "past")

        expect(listed).to contain_exactly(order_path(happened), order_path(cancelled))
      end

      it "says so when a tab is empty" do
        [ happened, cancelled ].each(&:destroy)

        get orders_path(tab: "past")

        expect(response.body).to include("Nenhuma encomenda anterior ainda.")
      end
    end

    it "starts from Minha conta" do
      sign_in create(:user)

      get orders_path

      crumbs = Nokogiri::HTML(response.body).css("nav[aria-label='Você está em'] li").map { |li| li.text.squish }
      expect(crumbs).to eq([ "Minha conta", "›", "Minhas encomendas" ])
    end

    it "counts the items beyond the first three" do
      user = create(:user)
      order = create(:order, user: user)
      5.times { |i| create(:order_item, order: order, product_name: "Item #{i}", position: i) }
      sign_in user

      get orders_path

      expect(response.body).to include("Item 2", "e mais 2 itens")
      expect(response.body).not_to include("Item 3")
    end
  end

  describe "GET /orders/:id" do
    let(:user) { create(:user) }

    before { sign_in user }

    it "shows the status in a sentence and each item with its price" do
      order = create(:order, user: user, status: "pending")
      create(:order_item, order: order, product_name: "Bolo de Morango", quantity: 2, unit_price: "45.00")
      create(:order_item, order: order, product_name: "Bolo de Abacaxi", weight: 1.5, unit_price: "80.00", position: 1)

      get order_path(order)

      page = Nokogiri::HTML(response.body).text.squish
      expect(page).to include("Encomenda recebida", "Vamos entrar em contato")
      expect(page).to include("Bolo de Morango", "2x R$ 45,00", "R$ 90,00")
      expect(page).to include("Bolo de Abacaxi", "1x 1,5 kg · R$ 80,00/kg", "R$ 120,00")
    end

    it "does not show another customer's order" do
      get order_path(create(:order))

      expect(response).to have_http_status(:not_found)
    end

    it "opens a WhatsApp chat about the order when the shop has a number" do
      SiteSetting.instance.update!(whatsapp: "(11) 98765-4321")
      order = create(:order, user: user)

      get order_path(order)

      link = Nokogiri::HTML(response.body).at_css("a[href^='https://wa.me/5511987654321']")
      expect(link.text).to eq("Falar sobre esta encomenda")
      expect(link["href"]).to include("encomenda%20n%C2%BA%20#{order.id}")
    end

    it "leaves the WhatsApp button out without a number" do
      SiteSetting.instance.update!(whatsapp: "")

      get order_path(create(:order, user: user))

      expect(response.body).not_to include("Falar sobre esta encomenda")
    end
  end
end
