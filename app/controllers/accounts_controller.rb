# "Minha conta": where the customer's orders, details and addresses start from.
class AccountsController < ApplicationController
  before_action :authenticate_user!

  def show
  end
end
