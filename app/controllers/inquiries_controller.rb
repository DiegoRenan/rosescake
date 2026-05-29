class InquiriesController < ApplicationController
  def new
    @inquiry = Inquiry.new
    @cart = current_cart
  end

  def create
    @cart = current_cart
    @inquiry = Inquiry.from_cart(@cart, inquiry_params)

    if @inquiry.save
      session.delete(:cart)
      redirect_to root_path, notice: "Sua encomenda foi enviada! Entraremos em contato em breve."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def inquiry_params
    params.require(:inquiry).permit(:name, :email, :phone, :message, :event_date)
  end
end
