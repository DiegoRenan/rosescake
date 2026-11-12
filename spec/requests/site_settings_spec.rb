require "rails_helper"

RSpec.describe "Admin::SiteSettings" do
  describe "without an admin session" do
    it "blocks access to the banner editor" do
      get edit_admin_site_settings_path
      expect(response).to redirect_to(new_admin_user_session_path)
    end
  end

  describe "with an admin session" do
    before { sign_in create(:admin_user) }

    describe "GET /admin/site_settings/edit" do
      it "renders the upload form" do
        get admin_site_settings_section_path("banner")

        expect(response).to have_http_status(:success)
        expect(response.body).to include('name="site_setting[hero_banner]"')
      end

      it "titles the page Configurações and shows a card linking each section" do
        get edit_admin_site_settings_path

        expect(response.body).to include("<title>Configurações — Admin</title>")
        expect(response.body).to match(%r{<h1[^>]*>Configurações</h1>})
        %w[banner contato custos medidas-caseiras].each do |slug|
          expect(response.body).to include(%(href="#{admin_site_settings_section_path(slug)}"))
        end
        expect(response.body).not_to include('name="site_setting[hero_banner]"')
      end

      it "opens each section on its own page with a way back" do
        %w[banner contato custos medidas-caseiras].each do |slug|
          get admin_site_settings_section_path(slug)

          expect(response).to have_http_status(:success)
          expect(response.body).to include(%(href="#{edit_admin_site_settings_path}"))
        end
      end
    end

    describe "PATCH /admin/site_settings" do
      it "attaches the logo, shows it in the shop's top bar and removes it again" do
        patch admin_site_settings_path, params: { section: "logo", site_setting: { logo: banner_file } }

        expect(response).to redirect_to(admin_site_settings_section_path("logo"))
        expect(SiteSetting.instance.logo).to be_attached
        get root_path
        expect(Nokogiri::HTML(response.body).at_css("nav img[alt='Adorno Sabores']")).to be_present
        expect(response.body).to include("bg-[#FCF4E7]")
        get admin_root_path
        expect(Nokogiri::HTML(response.body).at_css("aside img[alt='Adorno Sabores']")).to be_present

        patch admin_site_settings_path, params: { section: "logo", remove_logo: "1" }
        expect(SiteSetting.instance.logo).not_to be_attached
      end

      it "attaches the banner and redirects" do
        patch admin_site_settings_path, params: { section: "banner", site_setting: { hero_banner: banner_file } }

        expect(response).to redirect_to(admin_site_settings_section_path("banner"))
        expect(SiteSetting.instance.hero_banner).to be_attached
      end

      it "re-renders with errors for an invalid file type" do
        patch admin_site_settings_path,
              params: { site_setting: { hero_banner: banner_file(fixture: "banner.gif", type: "image/gif") } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(SiteSetting.instance.hero_banner).not_to be_attached
      end

      it "saves the shop's contact channels" do
        patch admin_site_settings_path, params: {
          section: "contato",
          site_setting: { whatsapp: "(11) 98765-4321", instagram: "@rosescake", facebook_url: "https://facebook.com/rosescake" }
        }

        expect(response).to redirect_to(admin_site_settings_section_path("contato"))
        expect(SiteSetting.instance).to have_attributes(whatsapp: "(11) 98765-4321", instagram: "@rosescake",
                                                        facebook_url: "https://facebook.com/rosescake")
      end

      it "re-renders with the error for a WhatsApp without area code" do
        patch admin_site_settings_path, params: { section: "contato", site_setting: { whatsapp: "98765-4321" } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("WhatsApp deve ter DDD e número")
      end
    end
  end
end
