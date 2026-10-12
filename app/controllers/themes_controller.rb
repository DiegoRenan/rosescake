# Grava o tema escolhido no botão de tema. Vai para o cookie, que vale para
# visitantes, e para as contas com sessão aberta neste navegador, para seguir
# a pessoa em outros aparelhos.
class ThemesController < ApplicationController
  def update
    theme = params[:theme]
    return head :unprocessable_content unless ThemePreference::THEMES.include?(theme)

    cookies.permanent[:theme] = theme
    [ current_user, current_admin_user ].compact.each { |account| account.update!(theme: theme) }

    head :no_content
  end
end
