require "rails_helper"

RSpec.describe "Font size" do
  def html(body)
    Nokogiri::HTML(body)
  end

  def font_size_of(body)
    html(body).at_css("html")["data-font-size"]
  end

  def controls_in(body, selector = "body")
    html(body).css("#{selector} [data-controller='font-size']")
  end

  it "shows a visitor the browser's own size until they pick another" do
    get root_path

    expect(font_size_of(response.body)).to eq("normal")
  end

  it "keeps a visitor's size across pages" do
    patch font_size_path, params: { font_size: "larger" }

    expect(response).to have_http_status(:no_content)
    get products_path
    expect(font_size_of(response.body)).to eq("larger")
  end

  it "saves a customer's size on their account, so it follows them to another device" do
    user = create(:user)
    sign_in user

    patch font_size_path, params: { font_size: "largest" }

    expect(user.reload.font_size).to eq("largest")
    cookies.delete(:font_size)
    get root_path
    expect(font_size_of(response.body)).to eq("largest")
  end

  it "saves an admin's size on their staff account" do
    admin = create(:admin_user)
    sign_in admin

    patch font_size_path, params: { font_size: "large" }

    expect(admin.reload.font_size).to eq("large")
    cookies.delete(:font_size)
    get admin_root_path
    expect(font_size_of(response.body)).to eq("large")
  end

  it "prefers the account's size over what this browser had" do
    sign_in create(:user, font_size: "large")
    cookies[:font_size] = "largest"

    get root_path

    expect(font_size_of(response.body)).to eq("large")
  end

  it "follows the browser while the account has not chosen yet" do
    sign_in create(:user)
    cookies[:font_size] = "largest"

    get root_path

    expect(font_size_of(response.body)).to eq("largest")
  end

  it "refuses a size outside the limits" do
    user = create(:user)
    sign_in user

    patch font_size_path, params: { font_size: "tiny" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.font_size).to be_nil
  end

  it "ignores an unknown size left in the cookie" do
    cookies[:font_size] = "huge"

    get root_path

    expect(font_size_of(response.body)).to eq("normal")
  end

  it "offers the control on the shop's top bar and phone menu" do
    get root_path

    expect(controls_in(response.body, "body > nav")).to be_present
    expect(controls_in(response.body, "#shop-mobile-nav")).to be_present
  end

  it "offers the control in the panel's sidebar and phone menu" do
    sign_in create(:admin_user)

    get admin_root_path

    expect(controls_in(response.body, "aside:not(#admin-mobile-nav)")).to be_present
    expect(controls_in(response.body, "#admin-mobile-nav")).to be_present
  end

  it "shows only A−, the level and A+ in the panel, leaving the title to screen readers" do
    sign_in create(:admin_user)

    get admin_root_path
    control = controls_in(response.body, "aside:not(#admin-mobile-nav)").first

    expect(control.at_css("span", text: "Tamanho das letras")["class"]).to eq("sr-only")
    expect(control.at_css("[aria-live]")["class"]).not_to include("sr-only")
  end

  it "can only grow from the browser's size, and stops at the largest" do
    get root_path
    control = controls_in(response.body).first

    expect(control.at_css("[aria-label='Diminuir letras']")["aria-disabled"]).to eq("true")
    expect(control.at_css("[aria-label='Aumentar letras']")["aria-disabled"]).to eq("false")
    expect(control.at_css("[aria-live]").text).to eq("100%")

    cookies[:font_size] = "largest"
    get root_path
    control = controls_in(response.body).first

    expect(control.at_css("[aria-label='Diminuir letras']")["aria-disabled"]).to eq("false")
    expect(control.at_css("[aria-label='Aumentar letras']")["aria-disabled"]).to eq("true")
    expect(control.at_css("[aria-live]").text).to eq("150%")
  end
end
