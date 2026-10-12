# Tema e tamanho das letras de quem está vendo a página.
module DisplayPreferencesHelper
  # What the A−/A+ control shows for each size (the CSS scale in
  # app/assets/tailwind/application.css).
  FONT_SIZE_LABELS = { "normal" => "100%", "large" => "112%", "larger" => "125%", "largest" => "150%" }.freeze

  # Light is the default.
  def current_theme
    saved_preference(:theme) == "dark" ? "dark" : "light"
  end

  # The browser's own size is "normal"; the A−/A+ control only goes up from it.
  def current_font_size
    font_size = saved_preference(:font_size)
    FontSizePreference::FONT_SIZES.include?(font_size) ? font_size : "normal"
  end

  private

  # A signed-in account's saved choice wins (the staff one inside the panel,
  # the customer one in the shop); otherwise the cookie the control sets, so
  # guests keep their choice too.
  def saved_preference(name)
    accounts = controller_path.start_with?("admin/") ? [ current_admin_user, current_user ] : [ current_user, current_admin_user ]
    accounts.compact.filter_map(&name).first || cookies[name]
  end
end
