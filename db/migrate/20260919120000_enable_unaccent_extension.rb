class EnableUnaccentExtension < ActiveRecord::Migration[8.1]
  # A busca do índice de receitas compara nome e categoria sem acento, para que
  # "pao" encontre "Pão de Ló" e "fuba" encontre "Bolo Caseiro de Fubá". Sem a
  # extensão o ILIKE é sensível a acento e a busca não acha nada.
  def change
    enable_extension "unaccent"
  end
end
