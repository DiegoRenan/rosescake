class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable and :trackable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable,
         :omniauthable, omniauth_providers: [ :google_oauth2 ]

  # Whether the "Continuar com o Google" button can work at all.
  def self.google_sign_in?
    ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present?
  end

  # Signs in the account Google vouches for, linking it by e-mail when it was
  # created with a password, or creating it. Google only hands out verified
  # e-mails, so the account needs no confirmation. Staff e-mails are refused:
  # admins sign in with their password only.
  def self.from_omniauth(auth)
    email = auth.info.email.to_s.strip.downcase
    return if email.blank? || auth.info.email_verified == false
    return if AdminUser.exists?(email: email)

    user = find_by(provider: auth.provider, uid: auth.uid) || find_or_initialize_by(email: email)
    user.provider = auth.provider
    user.uid = auth.uid
    user.name = auth.info.name.presence || email.split("@").first if user.name.blank?
    user.password = Devise.friendly_token[0, 20] if user.new_record?
    user.skip_confirmation!
    user.save
    user
  end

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
