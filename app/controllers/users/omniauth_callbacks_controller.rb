class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  def google_oauth2
    user = User.from_omniauth(request.env["omniauth.auth"])

    if user&.persisted?
      flash[:notice] = I18n.t("devise.omniauth_callbacks.success", kind: "Google")
      sign_in_and_redirect user, event: :authentication
    else
      redirect_to new_user_registration_path, alert: I18n.t("devise.omniauth_callbacks.failure", kind: "Google", reason: "e-mail não disponível")
    end
  end

  def failure
    redirect_to new_user_session_path, alert: I18n.t("devise.omniauth_callbacks.failure", kind: "Google", reason: failure_message)
  end
end
