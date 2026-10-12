module Recipes
  # Marks a recipe incomplete and queues the cascade that moves the products
  # built from it to review. It lives here so every entry point that downgrades
  # a recipe gets the update and the cascade together, never one without the
  # other.
  #
  # One expected outcome, so the Result carries no status. A recipe that cannot
  # be saved is exceptional (`update!` raises ActiveRecord::RecordInvalid), as it
  # was in the controller. The confirmation screen stays with the controller.
  class MarkIncomplete < ApplicationService
    Result = Data.define(:recipe)

    def initialize(recipe:)
      @recipe = recipe
    end

    def call
      Recipe.transaction do
        recipe.update!(status: "incomplete")
        # Active Job waits for the commit before dispatching (Rails 8.1's
        # `enqueue_after_transaction_commit` default), so the job never runs
        # against a recipe update that rolled back.
        RecipeStatusCascadeJob.perform_later(recipe.id)
      end

      Result.new(recipe:)
    end

    private

    attr_reader :recipe
  end
end
