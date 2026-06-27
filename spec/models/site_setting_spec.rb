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
end
