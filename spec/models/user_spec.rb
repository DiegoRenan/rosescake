require 'rails_helper'

RSpec.describe User, type: :model do
  describe "validations" do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
  end

  describe "associations" do
    it { is_expected.to have_many(:orders).dependent(:destroy) }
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
