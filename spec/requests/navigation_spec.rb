require "rails_helper"

RSpec.describe "Shop navigation" do
  def links_in(html, selector)
    Nokogiri::HTML(html).css("#{selector} a").map { |link| link["href"] }
  end

  def phone_menu(html)
    links_in(html, "#shop-mobile-nav")
  end

  def desktop_menu(html)
    links_in(html, "body > nav")
  end

  it "offers a visitor the same links on the phone menu as on the desktop bar" do
    get root_path

    expect(phone_menu(response.body)).to include(products_path, new_order_path, new_user_session_path,
                                                 new_user_registration_path)
    # The bar starts with the logo; everything after it is in the drawer too.
    expect(phone_menu(response.body)).to eq(desktop_menu(response.body).drop(1))
  end

  it "offers a signed-in customer their orders, account and sign out on the phone" do
    sign_in create(:user)

    get root_path

    expect(phone_menu(response.body)).to eq(desktop_menu(response.body).drop(1))
    menu = Nokogiri::HTML(response.body).at_css("#shop-mobile-nav")
    expect(phone_menu(response.body)).to include(orders_path, account_path)
    expect(menu.at_css("form[action='#{destroy_user_session_path}'] button").text).to eq("Sair")
  end

  it "wires the menu button to the drawer it opens" do
    get products_path

    button = Nokogiri::HTML(response.body).at_css("button[aria-controls='shop-mobile-nav']")
    expect(button["aria-expanded"]).to eq("false")
    expect(button["aria-label"]).to eq("Abrir menu")
  end

  it "puts the menu button in the left corner, before the logo" do
    get products_path

    first, second = Nokogiri::HTML(response.body).css("body > nav a, body > div > nav a, nav button[aria-controls='shop-mobile-nav']")
                                                 .select { |node| node["aria-controls"] == "shop-mobile-nav" || node["href"] == root_path }
    expect(first["aria-controls"]).to eq("shop-mobile-nav")
    expect(second["href"]).to eq(root_path)
  end
end
