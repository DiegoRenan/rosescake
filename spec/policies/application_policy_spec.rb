require "rails_helper"

# ApplicationPolicy drives every admin policy: full access for any AdminUser,
# nothing for customers or anonymous visitors.
RSpec.describe ApplicationPolicy do
  let(:record) { double("record") }

  %i[index? show? create? new? update? edit? destroy?].each do |action|
    it "permits ##{action} for an admin user" do
      policy = described_class.new(build(:admin_user), record)
      expect(policy.public_send(action)).to be(true)
    end

    it "forbids ##{action} for a customer user" do
      policy = described_class.new(build(:user), record)
      expect(policy.public_send(action)).to be(false)
    end

    it "forbids ##{action} for an anonymous visitor" do
      policy = described_class.new(nil, record)
      expect(policy.public_send(action)).to be(false)
    end
  end

  describe "Scope" do
    let(:scope) { double("scope", all: :all_records, none: :no_records) }

    it "returns all records for an admin" do
      expect(described_class::Scope.new(build(:admin_user), scope).resolve).to eq(:all_records)
    end

    it "returns no records for a non-admin" do
      expect(described_class::Scope.new(build(:user), scope).resolve).to eq(:no_records)
    end
  end
end
