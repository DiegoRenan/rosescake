module QuantityHelper
  # A text field instead of number_field: a number input refuses "1/2" and
  # shows the stored 0.5000 with a dot. Values come back as "0,5"; after a
  # failed save, what was typed comes back as typed.
  #
  # `fractions: false` asks phones for the decimal keypad, which has no "/" on
  # iOS, so it suits only quantities nobody writes as a fraction (an invoice
  # line, grams in a conversion).
  def quantity_field(form, attribute, fractions: true, **options)
    record = form.object
    raw = record.read_attribute_before_type_cast(attribute)
    value = record.errors.include?(attribute) && raw.is_a?(String) ? raw : QuantityInput.format(record.public_send(attribute))

    form.text_field attribute, value: value, autocomplete: "off",
                    inputmode: fractions ? nil : "decimal", **options
  end
end
