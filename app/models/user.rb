class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable

  include ThemePreference
  include FontSizePreference

  has_many :orders, dependent: :destroy
  # delete_all: destroying them one by one would hand the default around first.
  has_many :addresses, dependent: :delete_all
  has_one :default_address, -> { where(default: true) }, class_name: "Address", inverse_of: :user

  # Required at sign-up and never cleared afterwards, but an account created
  # before the name was asked can still change its password without one.
  validates :name, presence: true, if: -> { new_record? || will_save_change_to_name? }

  # Checkout asks for both on every order; an account still missing them takes
  # them from there.
  def fill_contact_from(order)
    self.name = order.customer_name if name.blank?
    self.phone = order.customer_phone if phone.blank?
    save if changed?
  end

  # "Tornar este o meu endereço padrão" at checkout: the address becomes the
  # default, reusing the saved one when it is already there.
  def save_address_from(order)
    fields = Address::FIELDS.excluding(:instructions).index_with { |field| order[:"delivery_#{field}"] }
    address = addresses.find_or_initialize_by(fields)
    address.update(instructions: order.delivery_instructions, default: true)
  end
end
