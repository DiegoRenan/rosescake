module QuantityInput
  # Reads a quantity the way it is written in a recipe booklet: "0,5", "1/2",
  # "1 1/2", "½". Returns nil for anything else, so the caller can keep the raw
  # text and let the model's numericality validation reject it.
  #
  # A dot followed by exactly three digits is a thousands separator ("1.000" is
  # a thousand, as anyone typing in pt-BR means it); any other dot is a decimal
  # point, so "0.5" still reads as a half.
  UNICODE_FRACTIONS = { "½" => "1/2", "⅓" => "1/3", "⅔" => "2/3", "¼" => "1/4", "¾" => "3/4", "⅛" => "1/8" }.freeze

  DECIMAL = /\A\d+(?:[.,]\d+)?\z/
  THOUSANDS = /\A\d{1,3}(?:\.\d{3})+(?:,\d+)?\z/
  FRACTION = %r{\A(?:(\d+) )?(\d+) ?/ ?(\d+)\z}

  module_function

  def parse(input)
    text = input.to_s.gsub(Regexp.union(UNICODE_FRACTIONS.keys)) { " #{UNICODE_FRACTIONS[_1]}" }.squish

    if (match = FRACTION.match(text))
      whole, numerator, denominator = match.captures
      return nil if denominator.to_i.zero?

      BigDecimal(whole || 0) + BigDecimal(numerator) / BigDecimal(denominator)
    elsif THOUSANDS.match?(text)
      BigDecimal(text.delete(".").tr(",", "."))
    elsif DECIMAL.match?(text)
      BigDecimal(text.tr(",", "."))
    end
  end

  # The value shown back in a quantity field: comma decimals, no padding zeros.
  def format(value)
    return nil if value.nil?

    BigDecimal(value.to_s).to_s("F").sub(/\.0+\z/, "").sub(/(\.\d*?)0+\z/, '\1').tr(".", ",")
  end
end
