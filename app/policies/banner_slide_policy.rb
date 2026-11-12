# frozen_string_literal: true

class BannerSlidePolicy < ApplicationPolicy
  def move?
    admin?
  end

  def toggle?
    update?
  end

  class Scope < ApplicationPolicy::Scope
  end
end
