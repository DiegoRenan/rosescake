class KitchenMeasure < Data.define(:code, :label, :plural, :default_quantity, :default_unit)
  # Household measures the recipes are written in ("1/2 colher de fermento",
  # "1 xícara de açúcar"). The codes are fixed here so recipe items can store
  # them safely; how much each one weighs or holds is configurable in
  # MeasureConversion. The defaults below only seed that table — and back it up
  # while a default row is missing — and follow the measure table the printed
  # handout declares (xícara 240 ml, c. sopa 15 ml, c. chá 5 ml).
  ALL = [
    new(code: "colher_cafe",      label: "Colher de café",      plural: "colheres de café",      default_quantity: BigDecimal("2.5"), default_unit: "ml"),
    new(code: "colher_cha",       label: "Colher de chá",       plural: "colheres de chá",       default_quantity: BigDecimal("5"),   default_unit: "ml"),
    new(code: "colher_sobremesa", label: "Colher de sobremesa", plural: "colheres de sobremesa", default_quantity: BigDecimal("10"),  default_unit: "ml"),
    new(code: "colher_sopa",      label: "Colher de sopa",      plural: "colheres de sopa",      default_quantity: BigDecimal("15"),  default_unit: "ml"),
    new(code: "xicara",           label: "Xícara",              plural: "xícaras",               default_quantity: BigDecimal("240"), default_unit: "ml"),
    new(code: "copo_americano",   label: "Copo americano",      plural: "copos americanos",      default_quantity: BigDecimal("190"), default_unit: "ml"),
    new(code: "pitada",           label: "Pitada",              plural: "pitadas",               default_quantity: BigDecimal("0.5"), default_unit: "g")
  ].freeze

  BY_CODE = ALL.index_by(&:code).freeze
  CODES = ALL.map(&:code).freeze

  # What a measure can be converted to: mass or volume, never a count.
  TARGET_UNITS = %w[g kg ml l].freeze

  def self.fetch(code)
    BY_CODE.fetch(code.to_s) { raise MeasurementUnit::UnknownUnitError, "Medida caseira desconhecida: #{code.inspect}" }
  end

  # How the measure reads next to a number: "1 colher de sopa", "2 colheres de
  # sopa" — the same rule as MeasurementUnit.name_for.
  def self.name_for(code, quantity = 1)
    measure = fetch(code)
    BigDecimal(quantity.to_s).abs >= 2 ? measure.plural : measure.label.downcase
  end

  def self.exists?(code)
    BY_CODE.key?(code.to_s)
  end

  def self.options_for_select
    ALL.map { |measure| [ measure.label, measure.code ] }
  end

  # Whether a measure can ever be converted to `code`: only an ingredient in
  # mass or volume can hold "1 colher" — there is no spoon of a box.
  def self.convertible_to?(code)
    TARGET_UNITS.any? { |target| MeasurementUnit.compatible?(code, target) }
  end

  def self.target_unit_options
    MeasurementUnit.options_for_select.select { |_label, code| code.in?(TARGET_UNITS) }
  end
end
