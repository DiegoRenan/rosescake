require 'rails_helper'

RSpec.describe AdminUser, type: :model do
  describe "validations" do
    subject { build(:admin_user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
  end

  it "does not use the confirmable module" do
    expect(AdminUser.devise_modules).not_to include(:confirmable)
  end
end
