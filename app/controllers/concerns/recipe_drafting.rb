# The recipe being put together from the ingredients page lives in the session,
# like the shop's cart, so it survives every search and filter on that page.
module RecipeDrafting
  extend ActiveSupport::Concern

  included do
    helper_method :recipe_draft
  end

  private

  def recipe_draft
    @recipe_draft ||= RecipeDraft.new(session[:recipe_draft])
  end

  def save_recipe_draft
    session[:recipe_draft] = recipe_draft.to_session
  end
end
