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
