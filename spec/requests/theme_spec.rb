require "rails_helper"

RSpec.describe "Theme" do
  def html(body)
    Nokogiri::HTML(body)
  end

  def theme_of(body)
    html(body).at_css("html")["data-theme"]
  end

  def toggles_in(body)
    html(body).css("button[data-controller='theme']")
  end

  it "shows a visitor the default theme until they pick another" do
    get root_path

    expect(theme_of(response.body)).to eq("light")
  end

  it "keeps a visitor's dark theme across pages" do
    cookies[:theme] = "dark"

    get root_path

    expect(theme_of(response.body)).to eq("dark")
    expect(toggles_in(response.body).map { |toggle| toggle["aria-pressed"] }).to all(eq("true"))
  end

  it "ignores a theme it does not know" do
    cookies[:theme] = "neon"

    get root_path

    expect(theme_of(response.body)).to eq("light")
  end

  it "lets a signed-in customer switch from the top bar and from the phone menu" do
    sign_in create(:user)

    get root_path

    expect(toggles_in(response.body).size).to eq(2)
    expect(html(response.body).css("#shop-mobile-nav button[data-controller='theme']")).to be_present
  end

  it "lets an admin switch from the panel, with the same choice as the shop" do
    sign_in create(:admin_user)
    cookies[:theme] = "dark"

    get admin_root_path

    expect(theme_of(response.body)).to eq("dark")
    expect(html(response.body).css("#admin-mobile-nav button[data-controller='theme']")).to be_present
    expect(html(response.body).css("aside:not(#admin-mobile-nav) button[data-controller='theme']")).to be_present
  end

  describe "saving the choice" do
    it "keeps a visitor's choice in the browser" do
      patch theme_path, params: { theme: "dark" }

      expect(response).to have_http_status(:no_content)
      get root_path
      expect(theme_of(response.body)).to eq("dark")
    end

    it "saves a customer's choice on their account, so it follows them to another device" do
      user = create(:user)
      sign_in user

      patch theme_path, params: { theme: "dark" }

      expect(user.reload.theme).to eq("dark")
      cookies.delete(:theme)
      get root_path
      expect(theme_of(response.body)).to eq("dark")
    end

    it "saves an admin's choice on their staff account" do
      admin = create(:admin_user)
      sign_in admin

      patch theme_path, params: { theme: "dark" }

      expect(admin.reload.theme).to eq("dark")
      cookies.delete(:theme)
      get admin_root_path
      expect(theme_of(response.body)).to eq("dark")
    end

    it "prefers the account's theme over what this browser had" do
      sign_in create(:user, theme: "light")
      cookies[:theme] = "dark"

      get root_path

      expect(theme_of(response.body)).to eq("light")
    end

    it "follows the browser while the account has not chosen yet" do
      sign_in create(:user)
      cookies[:theme] = "dark"

      get root_path

      expect(theme_of(response.body)).to eq("dark")
    end

    it "refuses a theme it does not know" do
      user = create(:user)
      sign_in user

      patch theme_path, params: { theme: "neon" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.theme).to be_nil
    end
  end
end
