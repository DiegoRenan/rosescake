require "rails_helper"

RSpec.describe "CartItems" do
  let(:turbo_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  # The element a stream action replaces, parsed from its <template>.
  def streamed(target)
    stream = Nokogiri::HTML(response.body).at_css("turbo-stream[action=replace][target=#{target}]")
    Nokogiri::HTML(stream.at_css("template").inner_html).at_css("##{target}")
  end

  describe "POST /cart_items" do
    it "adds an active product to the cart and redirects (HTML)" do
      product = create(:product)

      post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }

      expect(response).to have_http_status(:redirect)
    end

    it "responds with turbo streams updating the cart summary and badge" do
      product = create(:product)

      post cart_items_path,
           params: { product_id: product.id, quantity: product.min_quantity },
           headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include("cart_summary")
      expect(response.body).to include("cart_badge")
    end

    it "shows the badge and the new total once the first item goes in" do
      product = create(:product, price: "2.50", min_quantity: 25)

      post cart_items_path, params: { product_id: product.id, quantity: 25 }, headers: turbo_headers

      expect(streamed("cart_badge")["class"]).not_to include("hidden")
      expect(streamed("cart_badge").text.strip).to eq("25")
      expect(streamed("cart_total").text).to eq("R$ 62,50")
    end

    it "persists the added item in the session" do
      product = create(:product)

      post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }
      follow_redirect!

      get products_path
      expect(response.body).to include(product.name)
    end

    it "returns 404 for an inactive product" do
      product = create(:product, active: false)

      post cart_items_path, params: { product_id: product.id, quantity: 1 }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /cart_items for a product sold by weight" do
    let(:cake) { create(:product, :by_weight) }

    # Symbol keys within the request, strings once it went through the cookie.
    def cart_session
      session[:cart]&.map(&:with_indifferent_access)
    end

    it "adds the cake at the picked weight once the variation is acknowledged" do
      post cart_items_path, params: { product_id: cake.id, weight: "1.5", weight_acknowledged: "1" },
                            headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(cart_session.sole).to include("weight" => "1.5", "quantity" => 1, "unit" => "kg")
    end

    it "refuses a weight the product does not offer" do
      post cart_items_path, params: { product_id: cake.id, weight: "1.25", weight_acknowledged: "1" },
                            headers: turbo_headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Selecione o peso")
      expect(cart_session).to be_blank
    end

    it "refuses without the acknowledgement" do
      post cart_items_path, params: { product_id: cake.id, weight: "1.5" }, headers: turbo_headers

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("ciente da variação de peso")
      expect(cart_session).to be_blank
    end

    it "changes and removes a line by its key" do
      post cart_items_path, params: { product_id: cake.id, weight: "1.5", weight_acknowledged: "1" }

      patch cart_item_path("#{cake.id}-1500"), params: { quantity: 2 }
      expect(cart_session.sole["quantity"]).to eq(2)

      delete cart_item_path("#{cake.id}-1500"), headers: turbo_headers
      expect(response.body).to include(%(target="cart_item_#{cake.id}-1500"))
      expect(cart_session).to be_empty
    end
  end

  describe "PATCH /cart_items/:id" do
    it "updates the quantity and responds with turbo streams" do
      product = create(:product, min_quantity: 1)
      post cart_items_path, params: { product_id: product.id, quantity: 1 }

      patch cart_item_path(product.id), params: { quantity: 3 }, headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(response.body).to include("cart_summary")
      expect(response.body).to include("cart_badge")
    end

    it "does not let the quantity go below the product's minimum order" do
      product = create(:product, min_quantity: 12, price: 3)
      post cart_items_path, params: { product_id: product.id, quantity: 20 }

      patch cart_item_path(product.id), params: { quantity: 5 }, headers: turbo_headers

      expect(response.body).to include("12")
      expect(response.body).not_to match(/>\s*5\s*</)
    end

    it "removes the item when the quantity drops to zero" do
      product = create(:product, min_quantity: 1)
      post cart_items_path, params: { product_id: product.id, quantity: 1 }

      patch cart_item_path(product.id), params: { quantity: 0 }, headers: turbo_headers
      follow_redirect! if response.redirect?

      get new_order_path
      expect(response.body).not_to include("cart_item_#{product.id}")
    end

    it "redirects back for an HTML request" do
      product = create(:product, min_quantity: 1)
      post cart_items_path, params: { product_id: product.id, quantity: 1 }

      patch cart_item_path(product.id), params: { quantity: 2 }

      expect(response).to have_http_status(:redirect)
    end
  end

  describe "DELETE /cart_items/:id" do
    it "removes the item and responds with turbo streams" do
      product = create(:product)
      post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }

      delete cart_item_path(product.id), headers: turbo_headers

      expect(response).to have_http_status(:success)
      expect(response.body).to include("cart_item_#{product.id}")
      expect(streamed("cart_badge")["class"]).to include("hidden")
      expect(streamed("cart_total").text).to eq("R$ 0,00")
    end

    it "redirects to the order form for an HTML request" do
      product = create(:product)
      post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }

      delete cart_item_path(product.id)

      expect(response).to redirect_to(new_order_path)
    end
  end

  describe "the cart drawer" do
    it "is announced as a dialog" do
      get root_path

      panel = Nokogiri::HTML(response.body).at_css("[data-cart-drawer-target=panel]")
      expect(panel["role"]).to eq("dialog")
      expect(panel["aria-modal"]).to eq("true")
      expect(panel["aria-labelledby"]).to eq("cart_drawer_title")
    end

    it "does not let − drop the last unit; removing is the × button" do
      product = create(:product, name: "Bolo de cenoura", min_quantity: 1)

      post cart_items_path, params: { product_id: product.id, quantity: 1 }, headers: turbo_headers

      stream = Nokogiri::HTML(response.body).at_css("turbo-stream[action=update][target=cart_summary]")
      summary = Nokogiri::HTML(stream.at_css("template").inner_html)
      expect(summary.at_css("button[aria-label='Diminuir Bolo de cenoura']")["disabled"]).to be_present
      expect(summary.at_css("button[aria-label='Aumentar Bolo de cenoura']")["disabled"]).to be_nil
      expect(summary.at_css("button[aria-label='Remover Bolo de cenoura']")).to be_present
    end
  end
end
