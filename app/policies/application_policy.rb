# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    admin?
  end

  def show?
    admin?
  end

  def create?
    admin?
  end

  def new?
    create?
  end

  def update?
    admin?
  end

  def edit?
    update?
  end

  def destroy?
    admin?
  end

  private

  # The admin panel authorizes against AdminUser. Any authenticated staff
  # member currently has full access; refine with a role column later.
  def admin?
    user.is_a?(AdminUser)
  end

  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      admin? ? scope.all : scope.none
    end

    private

    attr_reader :user, :scope

    def admin?
      user.is_a?(AdminUser)
    end
  end
end
