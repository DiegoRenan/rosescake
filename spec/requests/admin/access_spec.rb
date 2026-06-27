require "rails_helper"

RSpec.describe "Admin access control" do
  describe "without an admin session" do
    it "redirects an anonymous visitor to the admin sign in" do
      get admin_root_path
      expect(response).to redirect_to(new_admin_user_session_path)
    end

    it "redirects a signed-in customer to the admin sign in" do
      sign_in create(:user)
      get admin_products_path
      expect(response).to redirect_to(new_admin_user_session_path)
    end
  end

  describe "with an admin session" do
    before { sign_in create(:admin_user) }

    it "grants access to the dashboard" do
      get admin_root_path
      expect(response).to have_http_status(:success)
    end

    it "grants access to the products index" do
      create(:product)
      get admin_products_path
      expect(response).to have_http_status(:success)
    end
  end
end
