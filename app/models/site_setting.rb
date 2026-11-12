class SiteSetting < ApplicationRecord
  has_one_attached :hero_banner
  # The brand logo in the shop's top bar; the text "Adorno" shows while there is none.
  has_one_attached :logo

  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_IMAGE_SIZE = 10.megabytes
  COSTING_METHODS = %w[last_purchase average_purchase].freeze

  validate :acceptable_hero_banner
  validate :acceptable_logo
  validates :costing_method, inclusion: { in: COSTING_METHODS }
  validates :costing_average_count, numericality: { only_integer: true, greater_than: 0 }
  validates :default_pricing_mode, inclusion: { in: Order::PRICING_MODES }
  validates :default_pricing_value, numericality: { greater_than: 0 }
  # Contact channels for the shop footer, all optional. WhatsApp is checked on
  # its digits so "(11) 98765-4321" and "+55 11 98765-4321" both pass.
  validate :whatsapp_has_a_full_number
  validates :instagram, format: { with: %r{\A(@?[\w.]+|https?://(www\.)?instagram\.com/[\w.]+/?)\z},
                                  message: "deve ser o perfil (@rosescake) ou o link dele" }, allow_blank: true
  validates :facebook_url, format: { with: %r{\Ahttps?://\S+\z}, message: "deve ser um link começando com https://" },
                           allow_blank: true

  # Returns the singleton settings record, creating it on first access.
  def self.instance
    first || create!
  end

  # "@rosescake", "rosescake" or the profile link, as the admin typed it.
  def instagram_url
    return if instagram.blank?

    instagram.start_with?("http") ? instagram : "https://instagram.com/#{instagram.delete_prefix('@')}"
  end

  private

  def whatsapp_has_a_full_number
    return if whatsapp.blank? || whatsapp.gsub(/\D/, "").length >= 10

    errors.add(:whatsapp, "deve ter DDD e número, como (11) 98765-4321")
  end

  def acceptable_logo
    return unless logo.attached?

    errors.add(:logo, "deve ser uma imagem PNG, JPG ou WEBP") unless logo.blob.content_type.in?(ALLOWED_IMAGE_TYPES)
    errors.add(:logo, "deve ter no máximo 10 MB") if logo.blob.byte_size > MAX_IMAGE_SIZE
  end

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
