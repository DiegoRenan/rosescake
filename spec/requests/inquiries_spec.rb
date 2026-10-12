require "rails_helper"

RSpec.describe "Inquiries" do
  let(:inquiry_params) do
    { inquiry: { name: "Ana Souza", email: "ana@example.com", phone: "(11) 98765-4321",
                 event_date: "2026-12-20", message: "Bolo de dois andares, tema jardim, 40 pessoas" } }
  end

  describe "GET /inquiries/new" do
    it "opens without an account" do
      get new_inquiry_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include("Bolo personalizado")
    end

    it "fills in who a signed in customer is" do
      sign_in create(:user, name: "Bia Lima", email: "bia@example.com", phone: "(21) 99999-0000")

      get new_inquiry_path

      form = Nokogiri::HTML(response.body)
      expect(form.at_css("#inquiry_name")["value"]).to eq("Bia Lima")
      expect(form.at_css("#inquiry_email")["value"]).to eq("bia@example.com")
      expect(form.at_css("#inquiry_phone")["value"]).to eq("(21) 99999-0000")
    end
  end

  describe "POST /inquiries" do
    it "saves a pending inquiry and thanks the visitor" do
      expect { post inquiries_path, params: inquiry_params }.to change(Inquiry, :count).by(1)

      inquiry = Inquiry.last
      expect(inquiry).to have_attributes(name: "Ana Souza", status: "pending", event_date: Date.new(2026, 12, 20))
      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to include("Recebemos seu pedido de orçamento")
    end

    it "keeps what was typed when something is missing" do
      inquiry_params[:inquiry][:message] = ""

      expect { post inquiries_path, params: inquiry_params }.not_to change(Inquiry, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Descrição do bolo")
      expect(Nokogiri::HTML(response.body).at_css("#inquiry_name")["value"]).to eq("Ana Souza")
    end

    it "drops a submission that filled the hidden field" do
      expect { post inquiries_path, params: inquiry_params.merge(website: "http://spam.example") }
        .not_to change(Inquiry, :count)

      expect(response).to redirect_to(root_path)
    end
  end
end
