require "rails_helper"

RSpec.describe "SiteSettings" do
  describe "GET /site_settings/edit" do
    it "renders the upload form" do
      get edit_site_settings_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include('name="site_setting[hero_banner]"')
    end

    it "shows the current banner preview when attached" do
      SiteSetting.instance.hero_banner.attach(banner_file)

      get edit_site_settings_path

      expect(response).to have_http_status(:success)
      expect(response.body).to include('alt="Banner atual do site"')
    end
  end

  describe "PATCH /site_settings" do
    it "attaches the banner and redirects" do
      patch site_settings_path, params: { site_setting: { hero_banner: banner_file } }

      expect(response).to redirect_to(edit_site_settings_path)
      expect(SiteSetting.instance.hero_banner).to be_attached

      follow_redirect!
      expect(response.body).to include("Banner atualizado com sucesso")
    end

    it "re-renders with errors for an invalid file type" do
      patch site_settings_path,
            params: { site_setting: { hero_banner: banner_file(fixture: "banner.gif", type: "image/gif") } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(SiteSetting.instance.hero_banner).not_to be_attached
    end
  end
end
