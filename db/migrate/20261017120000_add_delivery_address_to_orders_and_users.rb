# Onde entregar a encomenda, em campos separados para o CEP preencher o resto.
# Vazio nas encomendas feitas antes do checkout pedir o endereço. Na conta fica
# o endereço padrão do cliente, que preenche as próximas encomendas.
class AddDeliveryAddressToOrdersAndUsers < ActiveRecord::Migration[8.1]
  FIELDS = %i[zip street number complement neighborhood city state].freeze

  def change
    change_table :orders, bulk: true do |t|
      FIELDS.each { |field| t.string :"delivery_#{field}" }
      t.text :delivery_instructions
    end

    change_table :users, bulk: true do |t|
      FIELDS.each { |field| t.string :"address_#{field}" }
      t.text :address_instructions
    end
  end
end
