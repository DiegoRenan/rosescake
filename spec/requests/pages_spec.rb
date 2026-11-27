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

    describe "banner slides" do
      it "shows the simple banner while no slide is active" do
        create(:banner_slide, active: false)

        get root_path

        page = Nokogiri::HTML(response.body)
        expect(page.at_css("[aria-label='Destaques da loja']")).to be_nil
        expect(page.css("h1").map { |h| h.text.squish }).to eq([ "Adoce seus momentos especiais" ])
      end

      it "renders the slides in order, the first as the page's only h1, with a real button" do
        create(:banner_slide, title: "Bolos confeitados", cta_label: "Fazer Encomenda", cta_path: "/orders/new")
        create(:banner_slide, title: "Buffet de almoço", cta_label: "Pedir Orçamento", cta_path: "/inquiries/new")
        create(:banner_slide, title: "Escondido", active: false)

        get root_path

        page = Nokogiri::HTML(response.body)
        region = page.at_css("[aria-label='Destaques da loja']")
        expect(region["aria-roledescription"]).to eq("carrossel")
        slides = region.css("[data-carousel-target=slide]")
        expect(slides.map { |s| s["aria-label"] }).to eq([ "1 de 2: Bolos confeitados", "2 de 2: Buffet de almoço" ])
        expect(page.css("h1").map { |h| h.text.squish }).to eq([ "Bolos confeitados" ])
        expect(slides.last.at_css("h2").text.squish).to eq("Buffet de almoço")
        expect(slides.first.at_css("a[href='/orders/new']").text.squish).to eq("Fazer Encomenda")
        expect(slides.last.at_css("a[href='/inquiries/new']").text.squish).to eq("Pedir Orçamento")
      end

      it "loads only the first slide's image eagerly and hides the others from assistive tech" do
        create(:banner_slide)
        create(:banner_slide)

        get root_path

        slides = Nokogiri::HTML(response.body).css("[aria-label='Destaques da loja'] [data-carousel-target=slide]")
        expect(slides.first.at_css("img")["loading"]).to eq("eager")
        expect(slides.first.at_css("img")["fetchpriority"]).to eq("high")
        expect(slides.first["inert"]).to be_nil
        expect(slides.last.at_css("img")["loading"]).to eq("lazy")
        expect(slides.last["aria-hidden"]).to eq("true")
        expect(slides.last["inert"]).not_to be_nil
      end

      it "offers a phone crop through <picture> when the slide has one" do
        slide = create(:banner_slide)
        slide.mobile_image.attach(banner_file)

        get root_path

        source = Nokogiri::HTML(response.body).at_css("[aria-label='Destaques da loja'] picture source")
        expect(source["media"]).to eq("(max-width: 767px)")
      end

      it "shows pause, dots and arrows only when there is more than one slide" do
        create(:banner_slide)

        get root_path
        page = Nokogiri::HTML(response.body)
        expect(page.at_css("[aria-label='Destaques da loja'] button")).to be_nil

        create(:banner_slide)

        get root_path
        region = Nokogiri::HTML(response.body).at_css("[aria-label='Destaques da loja']")
        expect(region.css("button[data-carousel-target=dot]").size).to eq(2)
        expect(region.at_css("button[data-carousel-target=toggle]")["aria-label"]).to eq("Pausar apresentação")
        expect(region.at_css("button[aria-label='Próximo slide']")).not_to be_nil
      end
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
      # The share menu has its own links (share_spec); these are the contact channels.
      contact = footer.css("a[target=_blank]").reject { |link| link.ancestors("[data-controller=share]").any? }
      expect(contact.map { |link| link["href"] }).to eq([ "https://wa.me/5511987654321", "https://instagram.com/rosescake",
                                                           "https://facebook.com/rosescake" ])
      expect(contact.map { |link| link["rel"] }.uniq).to eq([ "noopener" ])
    end

    it "leaves out the channels that were not configured" do
      get root_path

      footer = Nokogiri::HTML(response.body).at_css("footer")
      expect(footer.css("a[href^='https://wa.me/55']")).to be_empty
      expect(footer.css("a[aria-label=Instagram], a[aria-label=Facebook]")).to be_empty
      expect(footer.text).not_to include("@rosescake.com.br")
      # The share menu's "E-mail" opens a blank message; none may point at a company address.
      expect(footer.css("a[href^=mailto]").map { |a| a["href"] }).to all(start_with("mailto:?"))
      expect(footer.text).not_to include("Contato")
    end
  end
end
