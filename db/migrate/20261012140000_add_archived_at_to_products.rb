# Arquivar tira o produto da lista do admin e da loja sem apagá-lo: as
# encomendas antigas continuam apontando para ele.
class AddArchivedAtToProducts < ActiveRecord::Migration[8.1]
  def change
    add_column :products, :archived_at, :datetime
    add_index :products, :archived_at
  end
end
