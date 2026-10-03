require "rails_helper"

RSpec.describe ContactHelper do
  describe "#whatsapp_url" do
    it "adds Brazil's country code to a number typed without it" do
      expect(helper.whatsapp_url("(11) 98765-4321")).to eq("https://wa.me/5511987654321")
      expect(helper.whatsapp_url("11 3456-7890")).to eq("https://wa.me/551134567890")
    end

    it "keeps a country code already typed" do
      expect(helper.whatsapp_url("+55 11 98765-4321")).to eq("https://wa.me/5511987654321")
    end

    it "gives no link for something too short to be a phone" do
      expect(helper.whatsapp_url("98765-4321")).to be_nil
      expect(helper.whatsapp_url(nil)).to be_nil
    end
  end

  describe "#tel_url" do
    it "dials a number with the country code as international" do
      expect(helper.tel_url("+55 11 98765-4321")).to eq("tel:+5511987654321")
      expect(helper.tel_url("(11) 98765-4321")).to eq("tel:11987654321")
    end
  end
end
