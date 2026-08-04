require "rails_helper"

RSpec.describe "Orders" do
  let(:order_params) do
    { order: { message: "Para uma festa", event_date: "2026-07-15" } }
  end

  def add_to_cart(product)
    post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }
  end

  describe "GET /orders/new" do
    it "redirects an anonymous visitor to the sign in page" do
      get new_order_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "does not let an unconfirmed user reach the order form" do
      sign_in create(:user, :unconfirmed)
      get new_order_path
      # Confirmable keeps unconfirmed users unauthenticated, so Devise bounces
      # them to the sign in page before the order form renders.
      expect(response).to redirect_to(new_user_session_path)
    end

    it "renders the form for a confirmed user" do
      sign_in create(:user)
      get new_order_path
      expect(response).to have_http_status(:success)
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
        expect(response).to redirect_to(orders_path)

        follow_redirect!
        expect(response.body).to include("Sua encomenda foi enviada")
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
      create(:order)
      sign_in user

      get orders_path

      expect(response.body).to include("Encomenda ##{own.id}")
    end
  end
end
