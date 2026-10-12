# CRUD of a NamedCategory table (ingredient or recipe categories), including the
# "Nova categoria" dialog of the owner's form (InlineCategoryCreation). The including controller names
# the two classes; the views are shared, under admin/shared/categories.
module CategoryManagement
  extend ActiveSupport::Concern

  include InlineCategoryCreation

  included do
    before_action :set_category, only: %i[edit update destroy]
    helper_method :category_class
  end

  def index
    @categories = policy_scope(category_class).ordered
    @owner_counts = owner_class.group(:category_id).count
    render "admin/shared/categories/index"
  end

  def new
    @category = category_class.new
    authorize @category
    render "admin/shared/categories/new"
  end

  def create
    @category = category_class.new(category_params)
    authorize @category
    saved = @category.save

    if inline_category_request?
      render_inline_category(saved)
    elsif saved
      redirect_to [ :admin, category_class ], notice: "Categoria criada com sucesso."
    else
      render "admin/shared/categories/new", status: :unprocessable_entity
    end
  end

  def edit
    render "admin/shared/categories/edit"
  end

  def update
    if @category.update(category_params)
      redirect_to [ :admin, category_class ], notice: "Categoria atualizada com sucesso."
    else
      render "admin/shared/categories/edit", status: :unprocessable_entity
    end
  end

  # `dependent: :restrict_with_error` keeps a category that is still in use, so
  # the return value has to be checked.
  def destroy
    if @category.destroy
      redirect_to [ :admin, category_class ], notice: "Categoria removida."
    else
      redirect_to [ :admin, category_class ], alert: @category.errors.full_messages.to_sentence
    end
  end

  private

  def set_category
    @category = category_class.find(params[:id])
    authorize @category
  end

  def category_params
    params.require(category_class.model_name.param_key).permit(:name)
  end
end
