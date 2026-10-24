require "rails_helper"

RSpec.describe "Phone mask" do
  def masked?(name)
    field = Nokogiri::HTML(response.body).at_css("input[name='#{name}']")
    field["type"] == "tel" && field["data-controller"] == "phone-mask" &&
      field["data-action"] == "input->phone-mask#format"
  end

  it "formats the phone on sign up and on the account page" do
    get new_user_registration_path
    expect(masked?("user[phone]")).to be(true)

    sign_in create(:user)
    get edit_user_registration_path
    expect(masked?("user[phone]")).to be(true)
  end

  it "formats the phone at checkout" do
    sign_in create(:user)
    product = create(:product)
    post cart_items_path, params: { product_id: product.id, quantity: product.min_quantity }
    get new_order_path
    expect(masked?("order[customer_phone]")).to be(true)
  end

  it "formats the shop's WhatsApp in the settings" do
    sign_in create(:admin_user)
    get admin_site_settings_section_path("contato")
    expect(masked?("site_setting[whatsapp]")).to be(true)
  end
end
