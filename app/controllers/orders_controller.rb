class OrdersController < ApplicationController
  before_action :authenticate_user!
  before_action :require_confirmed_email, only: %i[new create]

  # `?tab=` picks "Em andamento" or "Anteriores"; anything else lists them all.
  ORDER_TABS = %w[in_progress past].freeze

  def index
    @tab = params[:tab].presence_in(ORDER_TABS)
    orders = current_user.orders
    @counts = ORDER_TABS.index_with { |tab| orders.public_send(tab).count }
    # Each card shows its items with the product's photo.
    @orders = (@tab ? orders.public_send(@tab) : orders).recent
                .includes(items: { product: { image_attachment: :blob } })
  end

  def show
    @order = current_user.orders.includes(items: { product: { image_attachment: :blob } }).find(params[:id])
  end

  def new
    save_cart if current_cart.drop_unavailable_items.any?
    @cart = current_cart
    # A returning customer does not retype who they are: the account first,
    # then the last order for an account created before it had a name. The
    # address works the same way: the default from "Meus endereços", else the
    # last order's. With no default yet, offer to save this one.
    last = current_user.orders.recent.first
    default = current_user.default_address
    @order = Order.new(customer_name: current_user.name.presence || last&.customer_name,
                       customer_phone: current_user.phone.presence || last&.customer_phone,
                       save_address: default.nil?,
                       **(default || last)&.delivery_attributes.to_h)
    @addresses = current_user.addresses.default_first
  end

  def create
    result = Orders::PlaceOrder.call(cart: current_cart, user: current_user, params: order_params)
    save_cart if result.removed.any?
    removed = removed_message(result.removed)

    if result.placed?
      session.delete(:cart)
      redirect_to orders_path, notice: "Sua encomenda foi enviada! Entraremos em contato em breve.", alert: removed
    elsif result.empty_cart?
      redirect_to products_path, alert: removed || "Seu carrinho está vazio."
    else
      @order = result.order
      @cart = current_cart
      @addresses = current_user.addresses.default_first
      render :new, status: :unprocessable_entity
    end
  end

  private

  # The sentence naming what left the cart, or nil when nothing did.
  def removed_message(names)
    return if names.empty?

    verb = names.one? ? "não está mais disponível e foi removido" : "não estão mais disponíveis e foram removidos"
    "#{names.to_sentence} #{verb} do seu carrinho."
  end

  def order_params
    params.require(:order).permit(:customer_name, :customer_phone, :message, :event_date, :save_address,
                                  *Order::DELIVERY_ATTRIBUTES)
  end

  def require_confirmed_email
    return if current_user.confirmed?

    redirect_to root_path, alert: "Confirme seu e-mail antes de fazer uma encomenda."
  end
end
