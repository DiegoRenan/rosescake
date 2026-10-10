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

  describe "PUT /users" do
    it "updates the name and phone" do
      user = create(:user, name: "Ana", phone: nil)
      sign_in user

      put user_registration_path, params: {
        user: { name: "Ana Souza", phone: "(11) 98765-4321", current_password: "password123" }
      }

      expect(user.reload).to have_attributes(name: "Ana Souza", phone: "(11) 98765-4321")
    end
  end
end
