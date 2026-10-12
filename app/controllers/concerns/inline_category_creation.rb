# The "Nova categoria" dialog of an owner's form (ingredient, recipe, product)
# posts with `inline` and gets Turbo Streams back: the category select with the
# new category selected, so what was already typed in the form is never lost.
# The CRUD screens' own forms also accept Turbo Stream, hence the explicit flag.
# The including controller sets @category and defines `owner_class`.
module InlineCategoryCreation
  extend ActiveSupport::Concern

  included do
    helper_method :owner_class
  end

  private

  def inline_category_request?
    params[:inline].present? && request.format.turbo_stream?
  end

  def render_inline_category(saved)
    render "admin/shared/categories/create", status: saved ? :ok : :unprocessable_entity
  end
end
