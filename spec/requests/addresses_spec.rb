require "rails_helper"

RSpec.describe "Addresses" do
  let(:user) { create(:user) }
  let(:address_params) do
    { address: { zip: "01310-100", street: "Avenida Paulista", number: "1000", complement: "Apto 42",
                 neighborhood: "Bela Vista", city: "São Paulo", state: "SP" } }
  end

  before { sign_in user }

  it "asks a visitor to sign in" do
    sign_out user

    get addresses_path

    expect(response).to redirect_to(new_user_session_path)
  end

  describe "GET /account" do
    it "links to the orders, the account details and the addresses" do
      get account_path

      links = Nokogiri::HTML(response.body).css("main a, body a").map { |a| a["href"] }
      expect(links).to include(orders_path, edit_user_registration_path, addresses_path)
    end
  end

  describe "GET /addresses" do
    it "lists only the customer's addresses, the default first and marked" do
      create(:address, user: user, street: "Rua Augusta")
      create(:address, user: user, street: "Avenida Paulista").make_default!
      create(:address, street: "Rua de Outra Pessoa")

      get addresses_path

      cards = Nokogiri::HTML(response.body).css("article")
      expect(cards.map { |card| card.at_css("address").text.squish }).to match([ /\AAvenida Paulista/, /\ARua Augusta/ ])
      expect(cards.first.text).to include("Endereço padrão")
      expect(cards.last.at_css("form[action='#{default_address_path(user.addresses.find_by(street: "Rua Augusta"))}']")).to be_present
    end
  end

  describe "POST /addresses" do
    it "saves the address and goes back to the list" do
      expect { post addresses_path, params: address_params }.to change(user.addresses, :count).by(1)

      expect(user.addresses.last).to have_attributes(zip: "01310100", complement: "Apto 42", default: true)
      expect(response).to redirect_to(addresses_path)
    end

    it "shows the errors when something is missing" do
      post addresses_path, params: { address: address_params[:address].merge(street: "") }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Endereço não pode ficar em branco")
    end
  end

  describe "PATCH /addresses/:id" do
    it "changes the address" do
      address = create(:address, user: user)

      patch address_path(address), params: { address: { number: "2000" } }

      expect(address.reload.number).to eq("2000")
      expect(response).to redirect_to(addresses_path)
    end

    it "does not reach another customer's address" do
      other = create(:address)

      patch address_path(other), params: { address: { number: "2000" } }

      expect(response).to have_http_status(:not_found)
      expect(other.reload.number).to eq("1000")
    end
  end

  describe "PATCH /addresses/:id/default" do
    it "makes it the default" do
      create(:address, user: user)
      address = create(:address, user: user)

      patch default_address_path(address)

      expect(user.reload.default_address).to eq(address)
      expect(response).to redirect_to(addresses_path)
    end
  end

  describe "DELETE /addresses/:id" do
    it "removes it, leaving orders that used it alone" do
      address = create(:address, user: user)
      order = create(:order, user: user)

      expect { delete address_path(address) }.to change(user.addresses, :count).by(-1)

      expect(order.reload.delivery_street).to eq("Avenida Paulista")
      expect(response).to redirect_to(addresses_path)
    end
  end
end
