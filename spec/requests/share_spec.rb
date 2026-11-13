require "rails_helper"

RSpec.describe "Sharing the site" do
  def page = Nokogiri::HTML(response.body)

  def meta(property)
    page.at_css("meta[property='#{property}'], meta[name='#{property}']")&.[]("content")
  end

  # The links of one share menu (the page can have two: the product's and the footer's).
  def share_menu_links(menu)
    menu.css("a[target=_blank]").to_h { |link| [ link.text.strip, link["href"] ] }
  end

  describe "the footer menu on the home page" do
    before { get root_path }

    it "offers a share button that uses the native share sheet where there is one" do
      menu = page.at_css("footer [data-controller=share]")

      expect(menu).not_to be_nil
      expect(menu["data-share-url-value"]).to eq(root_url)
      expect(menu.at_css("summary").text.strip).to eq("Compartilhar")
      expect(menu.at_css("summary")["data-action"]).to eq("click->share#open")
    end

    it "links to each network with the site address filled in" do
      menu = page.at_css("footer [data-controller=share]")
      links = share_menu_links(menu)

      expect(links.keys).to eq([ "WhatsApp", "Facebook", "X (Twitter)", "Telegram", "E-mail" ])
      expect(CGI.unescape(links["WhatsApp"])).to include(root_url)
      expect(CGI.unescape(links["Facebook"])).to include("u=#{root_url}")
      expect(CGI.unescape(links["X (Twitter)"])).to include("url=#{root_url}")
      expect(links["E-mail"]).to start_with("mailto:?subject=")
      expect(menu.css("a[target=_blank]").map { |a| a["rel"] }.uniq).to eq([ "noopener noreferrer" ])
    end

    it "has a copy-link button and a status line for screen readers" do
      menu = page.at_css("footer [data-controller=share]")

      expect(menu.at_css("button[data-action='share#copy']").text.strip).to eq("Copiar link")
      expect(menu.at_css("[role=status][data-share-target=status]")).not_to be_nil
    end
  end

  describe "preview tags (Open Graph)" do
    it "describe the home page for WhatsApp, Facebook and Telegram" do
      get root_path

      expect(meta("og:site_name")).to eq("Adorno Sabores")
      expect(meta("og:title")).to include("Adorno Sabores")
      expect(meta("og:description")).to eq(ShareHelper::DEFAULT_DESCRIPTION)
      expect(meta("og:url")).to eq(root_url.chomp("/") + "/")
      expect(meta("twitter:card")).to eq("summary")
    end

    it "use the shop logo as the preview picture when there is one" do
      SiteSetting.instance.logo.attach(banner_file)

      get root_path

      expect(meta("og:image")).to start_with("http://www.example.com/")
      expect(meta("twitter:card")).to eq("summary_large_image")
    end

    it "do not carry the query string of a filtered list" do
      create(:product)

      get products_path(category_id: 1, page: 2)

      expect(meta("og:url")).to eq(products_url)
    end
  end

  describe "a product page" do
    let(:product) { create(:product, name: "Bolo de Morango", description: "Massa branca e <b>recheio</b> de morango.") }

    it "shares the product's own address and name" do
      get product_path(product)

      menu = page.at_css("[data-controller=share]")
      expect(menu["data-share-url-value"]).to eq(product_url(product))
      expect(menu["data-share-text-value"]).to include("Bolo de Morango")
      expect(CGI.unescape(share_menu_links(menu)["WhatsApp"])).to include(product_url(product))
    end

    it "previews with the product's description and photo" do
      product.image.attach(banner_file)

      get product_path(product)

      expect(meta("og:title")).to eq("Bolo de Morango — Adorno Sabores")
      expect(meta("og:description")).to eq("Massa branca e recheio de morango.")
      expect(meta("og:image")).to start_with("http://www.example.com/")
      expect(meta("og:url")).to eq(product_url(product))
    end

    it "falls back to a line with the name and price when there is no description" do
      product.update!(description: nil)

      get product_path(product)

      expect(meta("og:description")).to include("Bolo de Morango da Adorno Sabores")
    end
  end
end
