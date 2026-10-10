module ApplicationHelper
  def brl(value)
    return "—" if value.nil?

    number_to_currency(value, unit: "R$", separator: ",", delimiter: ".")
  end

  # Devise keeps the page `authenticate_user!` turned the visitor away from;
  # coming from the order form means they are signing in to finish an order.
  def signing_in_to_order?
    session["user_return_to"].to_s.start_with?(orders_path)
  end
end
