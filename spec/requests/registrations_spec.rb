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
      expect(response.body).not_to include(account_path)

      sign_in create(:user)
      get root_path

      expect(Nokogiri::HTML(response.body).at_css("nav a[href='#{account_path}']").text).to eq("Minha conta")
    end

    it "shows the account form with the name and phone filled in" do
      sign_in create(:user, name: "Ana Souza", phone: "(11) 98765-4321")

      get edit_user_registration_path

      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h1").text).to eq("Dados da conta")
      expect(page.at_css("input[name='user[name]']")["value"]).to eq("Ana Souza")
      expect(page.at_css("input[name='user[phone]']")["value"]).to eq("(11) 98765-4321")
    end
  end

  describe "PUT /users" do
    let(:user) { create(:user, name: "Ana", phone: nil, email: "ana@example.com") }

    before { sign_in user }

    it "saves the name and phone without asking for the password" do
      put user_registration_path, params: { section: "personal", user: { name: "Ana Souza", phone: "(11) 98765-4321" } }

      expect(user.reload).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
      expect(response).to redirect_to(edit_user_registration_path)
      follow_redirect!
      expect(response.body).to include("Dados da conta salvos.")
    end

    it "shows the errors in the section that was sent, open" do
      put user_registration_path, params: { section: "personal", user: { name: "" } }

      page = Nokogiri::HTML(response.body)
      open = page.css("details[open]")
      expect(open.size).to eq(1)
      expect(open.first.at_css("#error_explanation").text).to include("Nome não pode ficar em branco")
      expect(open.first.at_css("input[name='user[name]']")).to be_present
    end

    it "asks for the current password to change the e-mail" do
      put user_registration_path, params: { section: "email", user: { email: "nova@example.com" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.reload.unconfirmed_email).to be_nil
    end

    it "changes the e-mail with the current password, pending its confirmation" do
      put user_registration_path, params: { section: "email", user: { email: "nova@example.com", current_password: "password123" } }

      expect(user.reload.unconfirmed_email).to eq("nova@example.com")
      follow_redirect!
      expect(response.body).to include("Aguardando a confirmação de", "nova@example.com")
    end

    it "does not treat the same e-mail, typed differently, as a change" do
      put user_registration_path, params: { section: "personal", user: { name: "Ana Souza", email: " ANA@example.com " } }

      expect(user.reload.name).to eq("Ana Souza")
    end

    it "asks for the current password to change the password" do
      put user_registration_path, params: { section: "password", user: { password: "novasenha1", password_confirmation: "novasenha1" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.reload.valid_password?("password123")).to be(true)
    end

    it "changes the password with the current one" do
      put user_registration_path, params: { section: "password",
                                            user: { current_password: "password123", password: "novasenha1", password_confirmation: "novasenha1" } }

      expect(user.reload.valid_password?("novasenha1")).to be(true)
    end
  end

  describe "DELETE /users" do
    it "deletes the account and says so in Portuguese" do
      user = create(:user)
      sign_in user

      expect { delete user_registration_path }.to change(User, :count).by(-1)

      follow_redirect!
      expect(response.body).to include("Sua conta foi excluída.")
    end
  end
end
