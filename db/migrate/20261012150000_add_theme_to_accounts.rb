# Tema escolhido pelo cliente ou pela equipe, para valer em qualquer aparelho
# em que a pessoa entrar. Vazio enquanto ela não escolheu: fica o do navegador.
class AddThemeToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :theme, :string
    add_column :admin_users, :theme, :string
  end
end
