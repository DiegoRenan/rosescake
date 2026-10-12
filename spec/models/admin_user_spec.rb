require 'rails_helper'

RSpec.describe AdminUser, type: :model do
  describe "validations" do
    subject { build(:admin_user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to validate_inclusion_of(:theme).in_array(%w[light dark]).allow_nil }
    it { is_expected.to validate_inclusion_of(:font_size).in_array(%w[normal large larger largest]).allow_nil }
  end

  it "does not use the confirmable module" do
    expect(AdminUser.devise_modules).not_to include(:confirmable)
  end
end
