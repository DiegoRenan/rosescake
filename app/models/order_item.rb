class OrderItem < ApplicationRecord
  # Adding, changing or removing a line after the cost was calculated leaves
  # that frozen cost stale; Order#cost_stale? compares the two timestamps.
  belongs_to :order, touch: :items_changed_at
  # The product may be gone; product_name, unit_price and unit are the snapshot
  # that keeps the line readable and the revenue correct anyway.
  belongs_to :product, optional: true

  validates :product_name, presence: true
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:position, :id) }

  def subtotal
    BigDecimal(unit_price.to_s) * quantity
  end

  def product_available?
    product.present?
  end
end
