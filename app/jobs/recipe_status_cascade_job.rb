# Moves the products that depend on a recipe to "review" after that recipe is
# marked incomplete. Takes an id rather than the record: the cascade is derived
# again at execution time, so the result is right whenever the job happens to run.
class RecipeStatusCascadeJob < ApplicationJob
  queue_as :default

  def perform(recipe_id)
    recipe = Recipe.find_by(id: recipe_id)
    return if recipe.nil?

    # `update_all` on purpose: no validations, no callbacks. Scoping to
    # `complete` is what keeps this idempotent — a product already in review or
    # incomplete is no worse off, so it is left alone.
    Product.complete
           .where(id: recipe.affected_product_ids)
           .update_all(status: "review", updated_at: Time.current)
  end
end
