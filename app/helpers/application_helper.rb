module ApplicationHelper
  def brl(value)
    return "—" if value.nil?

    number_to_currency(value, unit: "R$", separator: ",", delimiter: ".")
  end
end
