require "rails_helper"

RSpec.describe "Pages" do
  describe "GET /" do
    it "renders the home page successfully" do
      category = create(:category)
      create(:product, category: category)

      get root_path

      expect(response).to have_http_status(:success)
    end

    it "renders even with no categories or products" do
      get root_path
      expect(response).to have_http_status(:success)
    end
  end
end
