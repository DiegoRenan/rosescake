# "Pedir de novo": the customer who orders the same thing every year starts
# from the last order instead of searching the menu for each item again.
class OrderRepeatsController < ApplicationController
  before_action :authenticate_user!

  def create
    order = current_user.orders.find(params[:order_id])
    repeat = current_cart.add_order(order)
    save_cart

    left_out = left_out_message(repeat.left_out)
    if repeat.left_out.size == order.items.size
      redirect_to order_path(order), alert: left_out || "Esta encomenda não tem itens para repetir."
    else
      redirect_to new_order_path, notice: added_message(order, repeat.repriced), alert: left_out
    end
  end

  private

  def added_message(order, repriced)
    message = "Os itens da encomenda ##{order.id} estão no seu carrinho, com os preços de hoje."
    return message if repriced.empty?

    "#{message} Mudou o preço de #{repriced.to_sentence}."
  end

  def left_out_message(names)
    return if names.empty?

    verb = names.one? ? "ficou de fora: saiu do cardápio ou o peso pedido" : "ficaram de fora: saíram do cardápio ou o peso pedido"
    "#{names.to_sentence} #{verb} não está mais disponível."
  end
end
