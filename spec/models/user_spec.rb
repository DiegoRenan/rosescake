require 'rails_helper'

RSpec.describe User, type: :model do
  describe "validations" do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to validate_inclusion_of(:theme).in_array(%w[light dark]).allow_nil }
    it { is_expected.to validate_inclusion_of(:font_size).in_array(%w[normal large larger largest]).allow_nil }

    it "asks a new account for a name but not for a phone" do
      expect(build(:user, name: "")).not_to be_valid
      expect(build(:user, phone: nil)).to be_valid
    end

    it "lets an account created before the name was asked change its password" do
      user = create(:user)
      user.update_columns(name: nil)

      expect(user.update(password: "novasenha123", password_confirmation: "novasenha123")).to be(true)
    end

    it "does not let a name be cleared" do
      user = create(:user)

      expect(user.update(name: "")).to be(false)
    end
  end

  describe "#fill_contact_from" do
    it "fills only what the account is missing" do
      user = create(:user, name: "Ana Souza", phone: nil)
      order = build(:order, customer_name: "Outro Nome", customer_phone: "(11) 98765-4321")

      user.fill_contact_from(order)

      expect(user.reload).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
    end
  end

  describe "#save_address_from" do
    let(:user) { create(:user) }

    it "adds the order's address as the default" do
      create(:address, user: user, street: "Rua Augusta")

      user.save_address_from(build(:order, delivery_street: "Avenida Paulista", delivery_complement: "Apto 42"))

      expect(user.reload.default_address).to have_attributes(street: "Avenida Paulista", complement: "Apto 42")
      expect(user.addresses.count).to eq(2)
    end

    it "reuses an address already saved instead of adding it again" do
      saved = create(:address, user: user)
      create(:address, user: user, street: "Rua Augusta", default: true)

      user.save_address_from(build(:order, delivery_complement: "", delivery_instructions: "Portaria 24h"))

      expect(user.addresses.count).to eq(2)
      expect(user.reload.default_address).to eq(saved)
      expect(saved.reload.instructions).to eq("Portaria 24h")
    end
  end

  describe "associations" do
    it { is_expected.to have_many(:orders).dependent(:destroy) }
    it { is_expected.to have_many(:addresses).dependent(:delete_all) }
  end

  describe "confirmable" do
    it "is not active for authentication until confirmed" do
      user = build(:user, :unconfirmed)
      expect(user.active_for_authentication?).to be(false)
    end

    it "is active for authentication once confirmed" do
      user = build(:user)
      expect(user.active_for_authentication?).to be(true)
    end
  end
end
