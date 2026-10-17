class RecipeDraft
  # The "carrinho" of a recipe being put together from the ingredients page:
  # just which ingredients were picked, in the order they were picked. Amounts,
  # units and the recipe's name are only asked on the review screen, so the
  # session never holds anything that has to be validated.
  #
  # `nil` session data means no draft is open; an empty list is an open draft
  # with nothing in it yet.
  def initialize(session_data = nil)
    @open = !session_data.nil?
    @ingredient_ids = Array(session_data&.fetch("ingredient_ids", nil)).map(&:to_i).uniq
  end

  attr_reader :ingredient_ids

  def open?
    @open
  end

  def start
    @open = true
  end

  def discard
    @open = false
    @ingredient_ids = []
  end

  def add(ingredient)
    start
    @ingredient_ids << ingredient.id unless include?(ingredient)
  end

  def remove(ingredient_id)
    @ingredient_ids.delete(ingredient_id.to_i)
  end

  # Keeps only these ids, in the draft's order: what the review form sent back
  # after the admin removed lines there.
  def keep(ids)
    ids = ids.map(&:to_i)
    @ingredient_ids &= ids
  end

  def include?(ingredient)
    @ingredient_ids.include?(ingredient.is_a?(Ingredient) ? ingredient.id : ingredient.to_i)
  end

  def empty?
    @ingredient_ids.empty?
  end

  def size
    @ingredient_ids.size
  end

  # Ingredients deleted or deactivated since they were picked simply drop out.
  def ingredients
    found = Ingredient.active.where(id: @ingredient_ids).index_by(&:id)
    @ingredient_ids.filter_map { |id| found[id] }
  end

  def to_session
    { "ingredient_ids" => @ingredient_ids } if open?
  end
end
