# "Meus endereços": the customer's saved delivery addresses. Orders keep their
# own copy, so changing or deleting one here leaves past orders alone.
class AddressesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_address, only: %i[edit update destroy default]

  def index
    @addresses = current_user.addresses.default_first
  end

  def new
    @address = current_user.addresses.build
  end

  def create
    @address = current_user.addresses.build(address_params)
    if @address.save
      redirect_to addresses_path, notice: "Endereço adicionado."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @address.update(address_params)
      redirect_to addresses_path, notice: "Endereço atualizado."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @address.destroy
    redirect_to addresses_path, notice: "Endereço excluído.", status: :see_other
  end

  def default
    @address.make_default!
    redirect_to addresses_path, notice: "Endereço padrão alterado.", status: :see_other
  end

  private

  def set_address
    @address = current_user.addresses.find(params[:id])
  end

  def address_params
    params.require(:address).permit(*Address::FIELDS, :default)
  end
end
