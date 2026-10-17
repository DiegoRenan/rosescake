class MeasurementUnit < Data.define(:code, :label, :dimension, :factor, :singular, :plural)
  # Units the costing engine understands.
  #
  # Mass and volume convert freely inside their own dimension (1 kg = 1000 g,
  # 1 l = 1000 ml). Every discrete unit gets a dimension of its own on purpose:
  # a "caixa" is not a "unidade" and there is no universal factor between them,
  # so asking for that conversion has to fail instead of quietly returning the
  # same number.
  class Error < StandardError; end
  class UnknownUnitError < Error; end
  class IncompatibleUnitsError < Error; end

  # factor = how many canonical units fit in one of me
  # singular/plural = how the unit reads next to a number ("2 pacotes", "1 kg")
  ALL = [
    new(code: "kg",      label: "Quilograma (kg)", dimension: :mass,    factor: 1000, singular: "kg",      plural: "kg"),
    new(code: "g",       label: "Grama (g)",       dimension: :mass,    factor: 1,    singular: "g",       plural: "g"),
    new(code: "l",       label: "Litro (l)",       dimension: :volume,  factor: 1000, singular: "l",       plural: "l"),
    new(code: "ml",      label: "Mililitro (ml)",  dimension: :volume,  factor: 1,    singular: "ml",      plural: "ml"),
    new(code: "unidade", label: "Unidade",         dimension: :unidade, factor: 1,    singular: "unidade", plural: "unidades"),
    new(code: "caixa",   label: "Caixa",           dimension: :caixa,   factor: 1,    singular: "caixa",   plural: "caixas"),
    new(code: "pacote",  label: "Pacote",          dimension: :pacote,  factor: 1,    singular: "pacote",  plural: "pacotes"),
    new(code: "lata",    label: "Lata",            dimension: :lata,    factor: 1,    singular: "lata",    plural: "latas"),
    new(code: "porcao",  label: "Porção",          dimension: :porcao,  factor: 1,    singular: "porção",  plural: "porções")
  ].freeze

  BY_CODE = ALL.index_by(&:code).freeze
  CODES = ALL.map(&:code).freeze

  def self.fetch(code)
    BY_CODE.fetch(code.to_s) { raise UnknownUnitError, "Unidade desconhecida: #{code.inspect}" }
  end

  def self.exists?(code)
    BY_CODE.key?(code.to_s)
  end

  # How `code` reads next to `quantity`: "porção" for 1 and 1,5, "porções" from
  # 2 up, as in Portuguese. A code outside the registry (a product's free-text
  # unit) comes back as it is.
  def self.name_for(code, quantity = 1)
    return code.to_s unless exists?(code)

    unit = fetch(code)
    BigDecimal(quantity.to_s).abs >= 2 ? unit.plural : unit.singular
  end

  # Weights and volumes in the unit that reads best: grams (or ml) under a
  # thousand, kg (or l) from there on. 4036 g is "4,036 kg" and 0,25 kg is
  # "250 g". Any other unit comes back as it is.
  def self.readable(quantity, unit)
    quantity = BigDecimal(quantity.to_s)
    small, big = { mass: %w[g kg], volume: %w[ml l] }[BY_CODE[unit.to_s]&.dimension]
    return [ quantity, unit ] unless small

    grams = convert(quantity, from: unit, to: small)
    grams >= 1000 ? [ convert(grams, from: small, to: big), big ] : [ grams, small ]
  end

  def self.compatible?(from, to)
    return false unless exists?(from) && exists?(to)

    fetch(from).dimension == fetch(to).dimension
  end

  # Exact for every pair in the registry: the factors are powers of ten, so the
  # division never repeats and the result needs no rounding.
  def self.convert(quantity, from:, to:)
    source = fetch(from)
    target = fetch(to)

    unless source.dimension == target.dimension
      raise IncompatibleUnitsError, "não é possível converter de #{source.label} para #{target.label}"
    end

    BigDecimal(quantity.to_s) * source.factor / target.factor
  end

  def self.options_for_select(dimension: nil)
    units = dimension ? ALL.select { |unit| unit.dimension == dimension } : ALL
    units.map { |unit| [ unit.label, unit.code ] }
  end

  # The units an amount expressed in `code` can be converted to — used to keep
  # the unit selects from offering an impossible conversion in the first place.
  def self.options_compatible_with(code)
    return options_for_select unless exists?(code)

    options_for_select(dimension: fetch(code).dimension)
  end
end
