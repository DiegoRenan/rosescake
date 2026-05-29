class Product < ApplicationRecord
  belongs_to :category
  has_one_attached :image

  validates :name, presence: true
  validates :price, presence: true,
                    numericality: { greater_than_or_equal_to: 0 }
  validates :min_quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit, presence: true
  validates :category, presence: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :for_category, ->(category) { where(category: category) }

  def image_or_placeholder
    image.attached? ? image : nil
  end

  def formatted_price
    ActionController::Base.helpers.number_to_currency(price, unit: "R$", separator: ",", delimiter: ".")
  end

  def display_unit
    "por #{min_quantity} #{unit}"
  end
end
