require "rails_helper"

RSpec.describe "User registrations" do
  describe "POST /users" do
    it "creates the account with the name and the optional phone" do
      expect {
        post user_registration_path, params: {
          user: { name: "Ana Souza", phone: "(11) 98765-4321", email: "ana@example.com",
                  password: "password123", password_confirmation: "password123" }
        }
      }.to change(User, :count).by(1)

      expect(User.last).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
    end

    it "refuses an account without a name" do
      expect {
        post user_registration_path, params: {
          user: { name: "", email: "ana@example.com", password: "password123", password_confirmation: "password123" }
        }
      }.not_to change(User, :count)

      expect(response.body).to include("Nome não pode ficar em branco")
    end
  end

  describe "GET /users/edit" do
    it "is linked from the menu once signed in" do
      get root_path
      expect(response.body).not_to include(edit_user_registration_path)

      sign_in create(:user)
      get root_path

      expect(Nokogiri::HTML(response.body).at_css("nav a[href='#{edit_user_registration_path}']").text).to eq("Minha conta")
    end

    it "shows the account form with the name and phone filled in" do
      sign_in create(:user, name: "Ana Souza", phone: "(11) 98765-4321")

      get edit_user_registration_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h2").text).to eq("Minha conta")
      expect(page.at_css("input[name='user[name]']")["value"]).to eq("Ana Souza")
      expect(page.at_css("input[name='user[phone]']")["value"]).to eq("(11) 98765-4321")
    end
  end

  describe "PUT /users" do
    it "updates the name and phone" do
      user = create(:user, name: "Ana", phone: nil)
      sign_in user

      put user_registration_path, params: {
        user: { name: "Ana Souza", phone: "(11) 98765-4321", current_password: "password123" }
      }

      expect(user.reload).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
    end

    it "shows the errors on the account form" do
      sign_in create(:user)

      put user_registration_path, params: { user: { name: "", current_password: "password123" } }

      expect(Nokogiri::HTML(response.body).at_css("#error_explanation").text).to include("Nome não pode ficar em branco")
    end
  end
end
