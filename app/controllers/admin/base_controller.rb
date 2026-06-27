module Admin
  class BaseController < ApplicationController
    include Pundit::Authorization

    layout "admin"

    before_action :authenticate_admin_user!
    after_action :verify_authorized, unless: :index_action?
    after_action :verify_policy_scoped, if: :index_action?

    rescue_from Pundit::NotAuthorizedError, with: :admin_not_authorized

    private

    def index_action?
      action_name == "index"
    end

    # Pundit policies authorize against the staff account, not the customer User.
    def pundit_user
      current_admin_user
    end

    def admin_not_authorized
      redirect_to admin_root_path, alert: "Você não tem permissão para essa ação."
    end
  end
end
