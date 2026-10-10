# Lets a decimal attribute take "1/2", "1 1/2" or "0,5" from a form (see
# QuantityInput). Text it cannot read is kept as typed, so the attribute's
# numericality validation still rejects it and the form shows it back.
module FractionalQuantity
  extend ActiveSupport::Concern

  class_methods do
    def fractional_quantity(*attributes)
      attributes.each do |attribute|
        define_method(:"#{attribute}=") do |value|
          super(value.is_a?(String) ? QuantityInput.parse(value) || value : value)
        end
      end
    end
  end
end
