class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable

  include ThemePreference
  include FontSizePreference

  has_many :orders, dependent: :destroy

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

  def default_address?
    address_street.present?
  end

  # The default address in the order's field names, to pre-fill checkout.
  def default_delivery_attributes
    Order::ADDRESS_FIELDS.to_h { |field| [ :"delivery_#{field}", self[:"address_#{field}"] ] }
  end

  # "Tornar este o meu endereço padrão" at checkout.
  def save_address_from(order)
    update(Order::ADDRESS_FIELDS.to_h { |field| [ :"address_#{field}", order[:"delivery_#{field}"] ] })
  end
end
