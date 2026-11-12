# One slide of the shop's home banner. The text and the button are real HTML
# laid over the photo (so they link, scale with the font-size control and are
# read by screen readers); the images carry no text.
class BannerSlide < ApplicationRecord
  MAX_SLIDES = 5
  # Where the button can point. The admin picks one, or types an https link.
  CTA_DESTINATIONS = {
    "Fazer encomenda" => "/orders/new",
    "Ver cardápio" => "/products",
    "Pedir orçamento" => "/inquiries/new"
  }.freeze
  CTA_PATH_FORMAT = %r{\A(/(?!/)\S*|https://\S+)\z}

  has_one_attached :desktop_image
  # Optional portrait crop for phones; the desktop image is used when absent.
  has_one_attached :mobile_image

  scope :ordered, -> { order(:position, :id) }
  scope :active, -> { where(active: true) }

  validates :title, presence: true, length: { maximum: 70 }
  validates :subtitle, length: { maximum: 160 }
  validates :cta_label, length: { maximum: 30 }
  validates :cta_label, presence: { message: "é obrigatório quando há um destino" }, if: -> { cta_path.present? }
  validates :cta_path, presence: { message: "é obrigatório quando há um texto de botão" }, if: -> { cta_label.present? }
  validates :cta_path, format: { with: CTA_PATH_FORMAT, message: "deve ser um caminho do site (/produtos) ou um link https://" },
                       allow_blank: true
  validate :desktop_image_present
  validate :acceptable_images
  validate :room_for_another_slide, on: :create

  before_validation :assign_position, on: :create

  # Swaps places with the neighbour above ("up") or below ("down").
  def move(direction)
    slides = self.class.ordered.to_a
    index = slides.index(self)
    target = direction.to_s == "up" ? index - 1 : index + 1
    return if index.nil? || target.negative? || target >= slides.size

    slides[index], slides[target] = slides[target], slides[index]
    transaction { slides.each_with_index { |slide, i| slide.update_columns(position: i + 1) } }
  end

  def cta?
    cta_label.present? && cta_path.present?
  end

  private

  def assign_position
    self.position = (self.class.maximum(:position) || 0) + 1 if position.to_i.zero?
  end

  def desktop_image_present
    errors.add(:desktop_image, "é obrigatória") unless desktop_image.attached?
  end

  def acceptable_images
    { desktop_image: desktop_image, mobile_image: mobile_image }.each do |name, image|
      next unless image.attached?

      errors.add(name, "deve ser uma imagem PNG, JPG ou WEBP") unless image.blob.content_type.in?(SiteSetting::ALLOWED_IMAGE_TYPES)
      errors.add(name, "deve ter no máximo 10 MB") if image.blob.byte_size > SiteSetting::MAX_IMAGE_SIZE
    end
  end

  def room_for_another_slide
    errors.add(:base, "O banner aceita no máximo #{MAX_SLIDES} slides. Remova um para criar outro.") if self.class.count >= MAX_SLIDES
  end
end
