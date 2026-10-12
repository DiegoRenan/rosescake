require "rails_helper"

RSpec.describe Inquiry do
  describe "validations" do
    subject { build(:inquiry) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_presence_of(:phone) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Inquiry::STATUSES) }

    it "needs a message to be created" do
      expect(build(:inquiry, message: "")).not_to be_valid
    end

    it "still lets an older inquiry without a message change status" do
      inquiry = create(:inquiry)
      inquiry.update_column(:message, nil)

      expect(inquiry.update(status: "contacted")).to be(true)
    end

    it "rejects a malformed email" do
      expect(build(:inquiry, email: "not-an-email")).not_to be_valid
    end
  end

  describe "factory" do
    it "builds a valid inquiry" do
      expect(build(:inquiry)).to be_valid
    end
  end

  describe ".recent" do
    it "orders by created_at descending" do
      old = create(:inquiry, created_at: 2.days.ago)
      fresh = create(:inquiry, created_at: 1.hour.ago)

      expect(Inquiry.recent).to eq([ fresh, old ])
    end
  end

  describe ".from_cart" do
    it "builds an inquiry from cart contents and params" do
      product = create(:product)
      cart = Cart.new
      cart.add(product, product.min_quantity)

      inquiry = Inquiry.from_cart(cart, {
        name: "Maria", email: "maria@example.com", phone: "11999999999",
        message: "Para uma festa", event_date: "2026-07-01"
      })

      expect(inquiry.name).to eq("Maria")
      expect(inquiry.email).to eq("maria@example.com")
      expect(inquiry.cart_summary).to include(product.name)
      expect(inquiry).to be_valid
    end
  end
end
