require "rails_helper"

RSpec.describe SiteSetting do
  describe ".instance" do
    it "returns the existing record without creating a new one" do
      existing = create(:site_setting)

      expect { expect(SiteSetting.instance).to eq(existing) }
        .not_to change(SiteSetting, :count)
    end

    it "creates a record when none exists" do
      expect { expect(SiteSetting.instance).to be_persisted }
        .to change(SiteSetting, :count).by(1)
    end
  end

  describe "hero banner validation" do
    subject(:setting) { create(:site_setting) }

    it "is valid without a banner attached" do
      expect(setting).to be_valid
    end

    it "accepts a PNG banner" do
      setting.hero_banner.attach(banner_file)
      expect(setting).to be_valid
    end

    it "rejects a banner with a disallowed content type" do
      setting.hero_banner.attach(banner_file(fixture: "banner.gif", type: "image/gif"))

      expect(setting).not_to be_valid
      expect(setting.errors[:hero_banner].join).to include("PNG")
    end

    it "rejects a banner larger than the size limit" do
      setting.hero_banner.attach(banner_file)
      setting.hero_banner.blob.update_column(:byte_size, SiteSetting::MAX_IMAGE_SIZE + 1)

      expect(setting).not_to be_valid
      expect(setting.errors[:hero_banner].join).to include("10 MB")
    end
  end

  describe "contact channels" do
    let(:setting) { SiteSetting.instance }

    it "leaves every channel optional" do
      setting.assign_attributes(whatsapp: "", instagram: "", facebook_url: "")
      expect(setting).to be_valid
    end

    it "wants a WhatsApp number with area code" do
      setting.whatsapp = "98765-4321"
      expect(setting).not_to be_valid

      setting.whatsapp = "+55 (11) 98765-4321"
      expect(setting).to be_valid
    end

    it "builds the Instagram link from a handle or keeps a link" do
      setting.instagram = "@rosescake"
      expect(setting.instagram_url).to eq("https://instagram.com/rosescake")

      setting.instagram = "https://www.instagram.com/rosescake/"
      expect(setting).to be_valid
      expect(setting.instagram_url).to eq("https://www.instagram.com/rosescake/")

      setting.instagram = "rosescake no insta"
      expect(setting).not_to be_valid
    end

    it "wants the Facebook page as a link" do
      setting.facebook_url = "facebook.com/rosescake"
      expect(setting).not_to be_valid
    end
  end
end
