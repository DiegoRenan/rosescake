# "Dados da conta" is split in sections, each saved on its own: name and phone
# go through without the current password; changing the e-mail or the password
# still asks for it, as Devise does by default.
class Users::RegistrationsController < Devise::RegistrationsController
  protected

  def update_resource(resource, params)
    if sensitive_change?(resource, params)
      resource.update_with_password(params)
    else
      resource.update_without_password(params.except(:current_password))
    end
  end

  # Back to the same screen, where the change shows.
  def after_update_path_for(_resource)
    edit_user_registration_path
  end

  private

  def sensitive_change?(resource, params)
    params[:password].present? || (params.key?(:email) && params[:email].to_s.strip.downcase != resource.email)
  end
end
