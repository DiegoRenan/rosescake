class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :configure_permitted_parameters, if: :devise_controller?

  private

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[name phone])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[name phone])
  end

  # Send staff to the admin dashboard after signing in; customers go home.
  def after_sign_in_path_for(resource)
    resource.is_a?(AdminUser) ? admin_root_path : super
  end

  def current_cart
    @current_cart ||= Cart.new(session[:cart])
  end

  def save_cart
    session[:cart] = current_cart.to_session
  end

  helper_method :current_cart
end
