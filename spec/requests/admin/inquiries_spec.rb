require "rails_helper"

RSpec.describe "Admin::Inquiries" do
  before { sign_in create(:admin_user) }

  describe "GET /admin/inquiries" do
    it "lists inquiries" do
      inquiry = create(:inquiry)
      get admin_inquiries_path
      expect(response).to have_http_status(:success)
      expect(response.body).to include(inquiry.name)
    end

    it "shows only the requested status" do
      create(:inquiry, name: "Ana Pendente", status: "pending")
      create(:inquiry, name: "Bia Contatada", status: "contacted")

      get admin_inquiries_path(status: "pending")

      expect(response.body).to include("Ana Pendente")
      expect(response.body).not_to include("Bia Contatada")
      expect(response.body).to include("Ver todos")
    end

    it "ignores a status it does not know" do
      create(:inquiry, name: "Bia Contatada", status: "contacted")

      get admin_inquiries_path(status: "whatever")

      expect(response.body).to include("Bia Contatada")
      expect(response.body).not_to include("Ver todos")
    end

    it "links the contact so it can be called, written or messaged" do
      create(:inquiry, email: "ana@example.com", phone: "(11) 98765-4321")

      get admin_inquiries_path

      expect(response.body).to include("mailto:ana@example.com")
      expect(response.body).to include("tel:11987654321")
      expect(response.body).to include("https://wa.me/5511987654321")
    end
  end

  describe "GET /admin/inquiries on a phone" do
    it "has a card per request, opening it, with the contact still at hand" do
      inquiry = create(:inquiry, name: "Ana Souza", email: "ana@example.com", phone: "(11) 98765-4321",
                                 event_date: Date.new(2026, 12, 5))

      get admin_inquiries_path

      cards = Nokogiri::HTML(response.body).css("ul[aria-label='Pedidos de orçamento'] > li")
      expect(cards.size).to eq(1)
      expect(cards.first.text.squish).to include("Ana Souza", "Evento em 05/12/2026", "Pendente", "Ver pedido")
      expect(cards.first.css("a").map { |link| link["href"] }).to eq([
        admin_inquiry_path(inquiry), "mailto:ana@example.com", "tel:11987654321", "https://wa.me/5511987654321"
      ])
    end
  end

  describe "PATCH /admin/inquiries/:id" do
    it "updates the status" do
      inquiry = create(:inquiry, status: "pending")

      patch admin_inquiry_path(inquiry), params: { inquiry: { status: "confirmed" } }

      expect(response).to redirect_to(admin_inquiry_path(inquiry))
      expect(inquiry.reload.status).to eq("confirmed")
    end
  end
end
