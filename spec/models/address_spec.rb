require "rails_helper"

RSpec.describe Address do
  let(:user) { create(:user) }

  describe "validations" do
    it "requires everything but the complement and the instructions" do
      %i[zip street number neighborhood city state].each do |field|
        expect(build(:address, field => "")).not_to be_valid, "expected #{field} to be required"
      end
      expect(build(:address, complement: nil, instructions: nil)).to be_valid
    end

    it "keeps the CEP as digits and the state as an upper-case abbreviation" do
      address = build(:address, zip: "01310-100", state: " sp ", complement: " ")

      expect(address).to have_attributes(zip: "01310100", state: "SP", complement: nil)
      expect(build(:address, zip: "0131010")).not_to be_valid
      expect(build(:address, state: "São Paulo")).not_to be_valid
    end
  end

  describe "the default" do
    it "is the first address, whatever was asked" do
      expect(create(:address, user: user, default: false)).to be_default
      expect(create(:address, user: user)).not_to be_default
    end

    it "moves to the address made default" do
      first = create(:address, user: user)
      second = create(:address, user: user)

      second.make_default!

      expect(first.reload).not_to be_default
      expect(user.reload.default_address).to eq(second)
    end

    it "goes to the newest address left when the default is deleted" do
      default = create(:address, user: user)
      create(:address, user: user, created_at: 2.days.ago)
      newest = create(:address, user: user, created_at: 1.day.ago)

      default.destroy

      expect(newest.reload).to be_default
    end
  end

  it "reads as a label" do
    address = build(:address, complement: "Apto 42")

    expect(address.lines).to eq([ "Avenida Paulista, 1000 — Apto 42", "Bela Vista — São Paulo/SP", "CEP 01310-100" ])
  end
end
