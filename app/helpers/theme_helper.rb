module ThemeHelper
  # Light is the default. A signed-in account's saved theme wins (the staff
  # one inside the panel, the customer one in the shop); otherwise the cookie
  # the theme toggle sets, so guests keep their choice too.
  def current_theme
    accounts = controller_path.start_with?("admin/") ? [ current_admin_user, current_user ] : [ current_user, current_admin_user ]
    theme = accounts.compact.filter_map(&:theme).first || cookies[:theme]
    theme == "dark" ? "dark" : "light"
  end
end
