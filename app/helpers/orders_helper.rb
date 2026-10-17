module OrdersHelper
  # Background and text colours of each status, shared by the status badge and
  # the admin calendar.
  ORDER_STATUS_COLORS = {
    "pending"   => "bg-amber-100 text-amber-800",
    "contacted" => "bg-blue-100 text-blue-800",
    "confirmed" => "bg-green-100 text-green-800",
    "completed" => "bg-teal-100 text-teal-800",
    "cancelled" => "bg-stone-200 text-stone-600"
  }.freeze

  def order_status_colors(status)
    ORDER_STATUS_COLORS[status]
  end

  # What the status means for the customer, in a sentence: the headline of an
  # order on "Minhas encomendas", with a line on what happens next.
  def order_headline(order)
    case order.status
    when "pending"
      [ "Encomenda recebida", "Vamos entrar em contato para confirmar os detalhes." ]
    when "contacted"
      [ "Combinando os detalhes", "Já falamos com você; falta confirmar a encomenda." ]
    when "confirmed"
      [ order.event_date ? "Confirmada para #{l(order.event_date, format: :long)}" : "Encomenda confirmada",
        "Está tudo certo, é só aguardar." ]
    when "completed"
      [ "Encomenda entregue", "Obrigado pela preferência! Esperamos que tenha gostado." ]
    when "cancelled"
      [ "Encomenda cancelada", nil ]
    end
  end

  # "2x Bolo de Morango" and, for one sold by weight, "1,5 kg".
  def order_item_label(item)
    label = "#{item.quantity}x #{item.product_name}"
    item.by_weight? ? "#{label} · #{Cart.format_kg(item.weight)} kg" : label
  end

  # The shop's WhatsApp with a first message naming the order, or nil when no
  # number is set in Configurações > Contato.
  def order_whatsapp_url(order)
    url = whatsapp_url(SiteSetting.instance.whatsapp)
    url && "#{url}?text=#{ERB::Util.url_encode("Olá! Quero falar sobre a encomenda nº #{order.id}.")}"
  end
end
