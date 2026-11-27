# What a product is good for ("Casamento", "Aniversário", "Sobremesa"). The shop
# shows them as "Ideal para" and filters the menu by them.
class Tag < ApplicationRecord
  include NamedCategory

  # Removing a tag only takes it off the products; they stay as they are.
  has_many :product_tags, dependent: :destroy
  has_many :products, through: :product_tags

  # The ones worth offering as a filter: at least one product on sale has them.
  scope :in_shop, -> { where(id: ProductTag.where(product_id: Product.active.select(:id)).select(:tag_id)) }

  # As the shop writes it: "casamento" reads "Casamento".
  def label
    name.upcase_first
  end
end
