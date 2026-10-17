# One of the customer's saved delivery addresses ("Meus endereços"). At most
# one is the default, which pre-fills checkout. An order copies the address
# into its own `delivery_*` fields (Order), so editing or deleting it here
# never changes an order already placed.
class Address < ApplicationRecord
  FIELDS = %i[zip street number complement neighborhood city state instructions].freeze
  ZIP_FORMAT = /\A\d{8}\z/
  STATE_FORMAT = /\A[A-Z]{2}\z/

  belongs_to :user

  validates :zip, :street, :number, :neighborhood, :city, :state, presence: true
  validates :zip, format: { with: ZIP_FORMAT, message: "deve ter 8 números" }, allow_blank: true
  validates :state, format: { with: STATE_FORMAT, message: "deve ser a sigla, como SP" }, allow_blank: true

  # The CEP is typed as "12345-678" but stored as digits.
  normalizes :zip, with: ->(zip) { zip.gsub(/\D/, "") }
  normalizes :state, with: ->(state) { state.strip.upcase }
  normalizes :complement, :instructions, with: ->(value) { value.strip.presence }

  scope :default_first, -> { order(default: :desc, created_at: :desc) }

  # The first address is the default; a new default takes over from the old one.
  before_validation -> { self.default = true unless user.addresses.where(default: true).where.not(id: id).exists? }, on: :create
  before_save -> { user.addresses.where.not(id: id).update_all(default: false) }, if: -> { default? && will_save_change_to_default? }
  # Deleting the default hands it to the newest address left.
  after_destroy -> { user.addresses.order(created_at: :desc).first&.make_default! }, if: :default?

  def make_default!
    update!(default: true)
  end

  # The address in the order's field names, to pre-fill checkout.
  def delivery_attributes
    FIELDS.to_h { |field| [ :"delivery_#{field}", self[field] ] }
  end

  # As it goes on a label: street and number, neighbourhood and city, CEP.
  def lines
    [
      [ "#{street}, #{number}", complement ].compact_blank.join(" — "),
      "#{neighborhood} — #{city}/#{state}",
      "CEP #{zip.to_s.sub(/\A(\d{5})(\d{3})\z/, '\1-\2')}"
    ]
  end
end
