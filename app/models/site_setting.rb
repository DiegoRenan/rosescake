class SiteSetting < ApplicationRecord
  has_one_attached :hero_banner

  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_IMAGE_SIZE = 10.megabytes
  COSTING_METHODS = %w[last_purchase average_purchase].freeze

  validate :acceptable_hero_banner
  validates :costing_method, inclusion: { in: COSTING_METHODS }
  validates :costing_average_count, numericality: { only_integer: true, greater_than: 0 }
  validates :default_pricing_mode, inclusion: { in: Order::PRICING_MODES }
  validates :default_pricing_value, numericality: { greater_than: 0 }

  # Returns the singleton settings record, creating it on first access.
  def self.instance
    first || create!
  end

  private

  def acceptable_hero_banner
    return unless hero_banner.attached?

    unless hero_banner.blob.content_type.in?(ALLOWED_IMAGE_TYPES)
      errors.add(:hero_banner, "deve ser uma imagem PNG, JPG ou WEBP")
    end

    if hero_banner.blob.byte_size > MAX_IMAGE_SIZE
      errors.add(:hero_banner, "deve ter no máximo 10 MB")
    end
  end
end
