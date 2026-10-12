require "rails_helper"

RSpec.describe "Pages" do
  describe "GET /" do
    it "renders the home page successfully" do
      category = create(:category)
      create(:product, category: category)

      get root_path

      expect(response).to have_http_status(:success)
    end

    it "offers a custom cake quote" do
      get root_path
      expect(response.body).to include(%(href="#{new_inquiry_path}"))
    end

    it "renders even with no categories or products" do
      get root_path
      expect(response).to have_http_status(:success)
    end

    it "links the footer to the configured WhatsApp, Instagram and Facebook" do
      SiteSetting.instance.update!(whatsapp: "(11) 98765-4321", instagram: "@rosescake",
                                   facebook_url: "https://facebook.com/rosescake")

      get root_path

      footer = Nokogiri::HTML(response.body).at_css("footer")
      links = footer.css("a[target=_blank]").map { |link| link["href"] }
      expect(links).to eq([ "https://wa.me/5511987654321", "https://instagram.com/rosescake",
                            "https://facebook.com/rosescake" ])
      expect(footer.css("a[target=_blank]").map { |link| link["rel"] }.uniq).to eq([ "noopener" ])
    end

    it "leaves out the channels that were not configured" do
      get root_path

      footer = Nokogiri::HTML(response.body).at_css("footer")
      expect(footer.text).not_to include("WhatsApp")
      expect(footer.css("a[aria-label=Instagram], a[aria-label=Facebook]")).to be_empty
      expect(footer.text).to include("contato@rosescake.com.br")
    end
  end
end
