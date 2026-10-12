require "rails_helper"

RSpec.describe "Admin::Categories" do
  before { sign_in create(:admin_user) }

  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }

  describe "POST /admin/categories" do
    it "creates a category from the CRUD screen" do
      expect {
        post admin_categories_path, params: { category: { name: "Bolos" } }, headers: turbo_stream
      }.to change(Category, :count).by(1)

      expect(response).to redirect_to(admin_categories_path)
    end

    context "from the product form dialog" do
      it "sends the category field back with the new category selected" do
        create(:category, name: "Doces")

        post admin_categories_path, params: { inline: 1, category: { name: "Bolos" } }, headers: turbo_stream

        expect(response).to have_http_status(:success)
        expect(Category.find_by(name: "Bolos").slug).to eq("bolos")

        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[product_category_field new_category_form])

        field = Nokogiri::HTML(streams.first.at_css("template").inner_html)
        expect(field.css("option").map(&:text)).to contain_exactly("Doces", "Bolos")
        expect(field.at_css("option[selected]").text).to eq("Bolos")
      end

      it "keeps the dialog open with the errors for a repeated name" do
        create(:category, name: "Doces")

        post admin_categories_path, params: { inline: 1, category: { name: "doces" } }, headers: turbo_stream

        expect(response).to have_http_status(:unprocessable_entity)
        streams = Nokogiri::HTML(response.body).css("turbo-stream")
        expect(streams.map { |stream| stream["target"] }).to eq(%w[new_category_form])
      end
    end
  end
end
