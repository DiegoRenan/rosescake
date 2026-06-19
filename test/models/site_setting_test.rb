require "test_helper"

class SiteSettingTest < ActiveSupport::TestCase
  def banner_file(fixture: "banner.png", type: "image/png")
    Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files", fixture), type)
  end

  test ".instance returns the existing record without creating a new one" do
    existing = site_settings(:default)
    assert_no_difference -> { SiteSetting.count } do
      assert_equal existing, SiteSetting.instance
    end
  end

  test ".instance creates a record when none exists" do
    SiteSetting.delete_all
    assert_difference -> { SiteSetting.count }, 1 do
      assert SiteSetting.instance.persisted?
    end
  end

  test "is valid without a banner attached" do
    assert site_settings(:default).valid?
  end

  test "accepts a PNG banner" do
    setting = site_settings(:default)
    setting.hero_banner.attach(banner_file)
    assert setting.valid?
  end

  test "rejects a banner with a disallowed content type" do
    setting = site_settings(:default)
    setting.hero_banner.attach(banner_file(fixture: "banner.gif", type: "image/gif"))
    assert_not setting.valid?
    assert_includes setting.errors[:hero_banner].join, "PNG"
  end

  test "rejects a banner larger than the size limit" do
    setting = site_settings(:default)
    setting.hero_banner.attach(banner_file)
    setting.hero_banner.blob.update_column(:byte_size, SiteSetting::MAX_IMAGE_SIZE + 1)
    assert_not setting.valid?
    assert_includes setting.errors[:hero_banner].join, "10 MB"
  end
end
