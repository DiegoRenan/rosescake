class OrdersController < ApplicationController
  before_action :authenticate_user!
  before_action :require_confirmed_email, only: %i[new create]

  def index
    @orders = current_user.orders.recent
  end

  def show
    @order = current_user.orders.find(params[:id])
  end

  def new
    @cart = current_cart
    @order = Order.new
  end

  def create
    @cart = current_cart
    @order = Order.from_cart(@cart, current_user, order_params)

    if @cart.empty?
      redirect_to products_path, alert: "Seu carrinho está vazio."
    elsif @order.save
      session.delete(:cart)
      redirect_to orders_path, notice: "Sua encomenda foi enviada! Entraremos em contato em breve."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def order_params
    params.require(:order).permit(:message, :event_date)
  end

  def require_confirmed_email
    return if current_user.confirmed?

    redirect_to root_path, alert: "Confirme seu e-mail antes de fazer uma encomenda."
  end
end
