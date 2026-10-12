# Tamanho das letras escolhido pelo cliente ou pela equipe, para valer em
# qualquer aparelho em que a pessoa entrar. Vazio enquanto ela não escolheu.
class AddFontSizeToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :font_size, :string
    add_column :admin_users, :font_size, :string
  end
end
