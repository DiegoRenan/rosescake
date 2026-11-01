require "rails_helper"

RSpec.describe "Google sign-in" do
  def mock_google(email: "ana@gmail.com", name: "Ana Souza", uid: "123")
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: uid, info: { email: email, name: name, email_verified: true }
    )
  end

  around do |example|
    OmniAuth.config.test_mode = true
    example.run
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "creates a confirmed account and signs it in" do
    mock_google

    expect { get user_google_oauth2_omniauth_callback_path }.to change(User, :count).by(1)

    expect(User.last).to have_attributes(email: "ana@gmail.com", name: "Ana Souza", provider: "google_oauth2", uid: "123")
    expect(User.last).to be_confirmed
    expect(response).to redirect_to(root_path)
  end

  it "links an existing password account with the same e-mail" do
    user = create(:user, email: "ana@gmail.com", name: "Ana")
    mock_google

    expect { get user_google_oauth2_omniauth_callback_path }.not_to change(User, :count)

    expect(user.reload).to have_attributes(provider: "google_oauth2", uid: "123", name: "Ana")
  end

  it "refuses an e-mail that belongs to an admin, without creating or signing anyone in" do
    create(:admin_user, email: "chef@gmail.com")
    mock_google(email: "Chef@gmail.com")

    expect { get user_google_oauth2_omniauth_callback_path }.not_to change(User, :count)

    expect(response).to redirect_to(new_user_registration_path)
    expect(controller.current_user).to be_nil
  end

  it "goes back to the sign-in page when Google refuses" do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied

    get user_google_oauth2_omniauth_callback_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it "offers the button on the sign-up page only when Google is configured" do
    allow(User).to receive(:google_sign_in?).and_return(true)
    get new_user_registration_path
    expect(response.body).to include("Continuar com o Google")

    allow(User).to receive(:google_sign_in?).and_return(false)
    get new_user_registration_path
    expect(response.body).not_to include("Continuar com o Google")
  end

  it "does not offer the button on the admin sign-in page" do
    allow(User).to receive(:google_sign_in?).and_return(true)

    get new_admin_user_session_path

    expect(response.body).not_to include("Continuar com o Google")
  end
end
