# Where a recipe screen was opened from, so its "Voltar" walks back the way
# the admin came: product → recipe → sub-recipe → … Travels as
# `?trail=product-4,recipe-12` on every link, form and redirect that stays on
# the recipe screen. Only ids travel; each step is looked up again on the way
# back, and one that no longer exists ends the trail at the recipe list.
class RecipeTrail
  STEP = /\A(product|recipe)-(\d+)\z/
  # Long enough for any real nesting; keeps a looping walk from growing the URL.
  MAX_STEPS = 10
  MODELS = { "product" => Product, "recipe" => Recipe }.freeze

  def self.parse(value)
    steps = value.to_s.split(",").filter_map do |step|
      type, id = STEP.match(step)&.captures
      [ type, id.to_i ] if type
    end
    new(steps)
  end

  def initialize(steps = [])
    @steps = steps.last(MAX_STEPS)
  end

  def any?
    @steps.any?
  end

  # The trail one level deeper: from this screen into the next recipe.
  def push(record)
    self.class.new(@steps + [ [ record.model_name.singular, record.id ] ])
  end

  # Merged into recipe-screen URLs; empty when there is nowhere special to go.
  def to_params
    any? ? { trail: @steps.map { |type, id| "#{type}-#{id}" }.join(",") } : {}
  end

  # The record the screen was opened from, and the trail that screen had.
  def back
    return unless any?

    type, id = @steps.last
    record = MODELS.fetch(type).find_by(id: id)
    [ record, self.class.new(@steps[0...-1]) ] if record
  end

  # Every screen on the way here, oldest first, each with the trail it had —
  # the breadcrumb. nil when any of them is gone: the walk no longer holds.
  def screens
    @steps.each_with_index.map do |(type, id), index|
      record = MODELS.fetch(type).find_by(id: id) or return
      [ record, self.class.new(@steps.first(index)) ]
    end
  end
end
