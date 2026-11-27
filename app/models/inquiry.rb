class Inquiry < ApplicationRecord
  include RefreshesAdminDashboard

  STATUSES = %w[pending contacted confirmed cancelled].freeze

  validates :name, presence: true
  validates :email, presence: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, presence: true
  # The shop form is useless without a description of the cake. Only on create,
  # so the admin can still change the status of older inquiries without one.
  validates :message, presence: true, on: :create
  validates :status, inclusion: { in: STATUSES }

  scope :recent, -> { order(created_at: :desc) }

  def self.from_cart(cart, params)
    new(
      name:         params[:name],
      email:        params[:email],
      phone:        params[:phone],
      message:      params[:message],
      event_date:   params[:event_date],
      cart_summary: cart.to_summary_text
    )
  end
end
