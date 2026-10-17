# Onde entregar a encomenda, informado pelo cliente ao finalizar. Vazio nas
# encomendas feitas antes do checkout pedir o endereço.
class AddDeliveryAddressToOrders < ActiveRecord::Migration[8.1]
  def change
    add_column :orders, :delivery_address, :text
  end
end
