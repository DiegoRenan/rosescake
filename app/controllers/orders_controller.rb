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
    drop_unavailable_items
    @cart = current_cart
    # A returning customer does not retype who they are: the account first,
    # then the last order for an account created before it had a name.
    last = current_user.orders.recent.first
    @order = Order.new(customer_name: current_user.name.presence || last&.customer_name,
                       customer_phone: current_user.phone.presence || last&.customer_phone)
  end

  def create
    # Prune before building: cart.total is summed from the cart lines, so
    # removing an item afterwards would break order.total == sum of its items.
    removed = drop_unavailable_items
    @cart = current_cart
    @order = Order.from_cart(@cart, current_user, order_params)

    if @cart.empty?
      redirect_to products_path, alert: removed.presence || "Seu carrinho está vazio."
    elsif @order.save
      current_user.fill_contact_from(@order)
      session.delete(:cart)
      redirect_to orders_path, notice: "Sua encomenda foi enviada! Entraremos em contato em breve.", alert: removed
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  # Drops cart lines whose product is no longer on offer and returns the
  # message naming them, or nil when nothing was dropped.
  def drop_unavailable_items
    unavailable = current_cart.unavailable_product_ids
    return nil if unavailable.empty?

    names = current_cart.items.select { |i| unavailable.include?(i.product_id) }.map(&:name).uniq
    unavailable.each { |product_id| current_cart.remove_product(product_id) }
    save_cart

    verb = names.one? ? "não está mais disponível e foi removido" : "não estão mais disponíveis e foram removidos"
    "#{names.to_sentence} #{verb} do seu carrinho."
  end

  def order_params
    params.require(:order).permit(:customer_name, :customer_phone, :message, :event_date)
  end

  def require_confirmed_email
    return if current_user.confirmed?

    redirect_to root_path, alert: "Confirme seu e-mail antes de fazer uma encomenda."
  end
end
