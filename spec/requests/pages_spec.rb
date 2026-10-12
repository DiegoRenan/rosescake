require "rails_helper"

RSpec.describe "Pages" do
  describe "GET /" do
    it "renders the home page successfully" do
      category = create(:category)
      create(:product, category: category)

      get root_path

      expect(response).to have_http_status(:success)
    end

    it "shows the category carousel to assistive tech one slide at a time, with a pause button" do
      create(:category, name: "Doces")
      create(:category, name: "Salgados")

      get root_path

      page = Nokogiri::HTML(response.body)
      carousel = page.at_css("[data-controller=carousel]")
      expect(carousel["aria-roledescription"]).to eq("carrossel")
      expect(carousel["class"]).to include("hidden lg:block")
      expect(carousel.css("[data-carousel-target=slide]").map { |slide| slide["aria-label"] }).to eq([ "Doces", "Salgados" ])
      expect(carousel.at_css("button[data-carousel-target=toggle]")["aria-label"]).to eq("Pausar apresentação")
      expect(page.css("h2").map { |h| h.text.strip }).not_to include("Doces")
    end

    it "loads the cart's products in one query, not one per item" do
      3.times { |n| post cart_items_path, params: { product_id: create(:product, name: "Doce #{n}").id, quantity: 1 } }

      lookups = []
      callback = ->(*, payload) { lookups << payload[:sql] if payload[:sql].match?(/FROM "products" WHERE "products"\."id" = \$1 LIMIT/) }
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { get root_path }

      expect(response.body).to include("Doce 0").and include("Doce 2")
      expect(lookups).to be_empty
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
