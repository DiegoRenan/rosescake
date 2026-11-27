require "rails_helper"

RSpec.describe "Version in the footer" do
  let(:version) { "Versão #{Rosescake::VERSION}" }

  def footer_text
    Nokogiri::HTML(response.body).css("footer").text.squish
  end

  it "shows the running version on admin screens" do
    sign_in create(:admin_user)

    [ admin_root_path, admin_recipes_path ].each do |path|
      get path

      expect(footer_text).to include(version)
    end
  end

  it "keeps the version off the shop, even for a signed-in admin" do
    sign_in create(:admin_user)

    get root_path

    expect(response.body).not_to include(version)
  end

  it "keeps the version off the admin sign-in page" do
    get new_admin_user_session_path

    expect(response.body).not_to include(version)
  end
end
