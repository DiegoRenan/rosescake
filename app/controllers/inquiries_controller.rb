# Pedido de orçamento de bolo personalizado, aberto a quem não tem conta. Chega
# ao admin em "Pedidos de orçamento".
class InquiriesController < ApplicationController
  SENT = "Recebemos seu pedido de orçamento. Entraremos em contato pelo WhatsApp ou e-mail.".freeze

  rate_limit to: 5, within: 1.hour, only: :create,
             with: -> { redirect_to new_inquiry_path, alert: "Muitos pedidos seguidos. Tente de novo mais tarde ou fale pelo WhatsApp." }

  def new
    # Someone signed in does not retype who they are.
    @inquiry = Inquiry.new
    return unless user_signed_in?

    @inquiry.assign_attributes(name: current_user.name, email: current_user.email, phone: current_user.phone)
  end

  def create
    # A bot fills the hidden "website" field; act as if it went through.
    return redirect_to(root_path, notice: SENT) if params[:website].present?

    @inquiry = Inquiry.new(inquiry_params)
    if @inquiry.save
      redirect_to root_path, notice: SENT
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def inquiry_params
    params.require(:inquiry).permit(:name, :email, :phone, :event_date, :message)
  end
end
