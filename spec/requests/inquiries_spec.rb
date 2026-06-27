require "rails_helper"

RSpec.describe "Inquiries" do
  let(:valid_params) do
    {
      inquiry: {
        name: "Maria Silva",
        email: "maria@example.com",
        phone: "11999999999",
        message: "Quero encomendar um bolo",
        event_date: "2026-07-15"
      }
    }
  end

  describe "GET /inquiries/new" do
    it "renders the new inquiry form" do
      get new_inquiry_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /inquiries" do
    context "with valid params" do
      it "creates an inquiry and redirects to the home page" do
        expect {
          post inquiries_path, params: valid_params
        }.to change(Inquiry, :count).by(1)

        expect(response).to redirect_to(root_path)
        follow_redirect!
        expect(response.body).to include("Sua encomenda foi enviada")
      end

      it "captures the cart contents into the inquiry summary" do
        product = create(:product)
        post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }

        post inquiries_path, params: valid_params

        expect(Inquiry.last.cart_summary).to include(product.name)
      end
    end

    context "with invalid params" do
      it "does not create an inquiry and re-renders the form" do
        expect {
          post inquiries_path, params: { inquiry: { name: "", email: "bad", phone: "" } }
        }.not_to change(Inquiry, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
