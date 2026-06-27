class Order < ApplicationRecord
  STATUSES = %w[pending contacted confirmed cancelled].freeze

  belongs_to :user

  validates :status, inclusion: { in: STATUSES }

  scope :recent, -> { order(created_at: :desc) }

  def self.from_cart(cart, user, params)
    new(
      user:         user,
      message:      params[:message],
      event_date:   params[:event_date],
      cart_summary: cart.to_summary_text,
      total:        cart.total
    )
  end
end
