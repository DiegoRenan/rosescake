require "test_helper"

class SiteSettingsControllerTest < ActionDispatch::IntegrationTest
  def banner_file(fixture: "banner.png", type: "image/png")
    Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files", fixture), type)
  end

  test "GET edit renders the upload form" do
    get edit_site_settings_path
    assert_response :success
    assert_select "input[type=file][name=?]", "site_setting[hero_banner]"
  end

  test "PATCH update attaches the banner and redirects" do
    patch site_settings_path, params: { site_setting: { hero_banner: banner_file } }

    assert_redirected_to edit_site_settings_path
    assert SiteSetting.instance.hero_banner.attached?
    follow_redirect!
    assert_match "Banner atualizado com sucesso", @response.body
  end

  test "PATCH update re-renders with errors for an invalid file type" do
    patch site_settings_path,
          params: { site_setting: { hero_banner: banner_file(fixture: "banner.gif", type: "image/gif") } }

    assert_response :unprocessable_entity
    assert_not SiteSetting.instance.hero_banner.attached?
  end

  test "GET edit shows the current banner preview when attached" do
    SiteSetting.instance.hero_banner.attach(banner_file)

    get edit_site_settings_path
    assert_response :success
    assert_select "img[alt=?]", "Banner atual do site"
  end
end
