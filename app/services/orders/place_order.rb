module Orders
  # Turns the customer's cart into an order: drops what left the menu, builds
  # the order from the cart (prices as they were when added, see
  # Order.from_cart), saves it and fills the account's blank name and phone
  # from it, and its default address when the customer asked for that.
  #
  # The session stays with the controller: this changes the Cart it is given,
  # and the controller writes it back or clears it.
  class PlaceOrder < ApplicationService
    # `removed` are the names dropped from the cart, whatever the outcome.
    Result = Data.define(:status, :order, :removed) do
      def placed? = status == :placed
      def empty_cart? = status == :empty_cart
    end

    def initialize(cart:, user:, params:)
      @cart = cart
      @user = user
      @params = params
    end

    def call
      # Prune before building: cart.total is summed from the cart lines, so
      # removing an item afterwards would break order.total == sum of its items.
      removed = cart.drop_unavailable_items
      return Result.new(status: :empty_cart, order: nil, removed:) if cart.empty?

      order = Order.from_cart(cart, user, params)
      return Result.new(status: :invalid, order:, removed:) unless order.save

      user.fill_contact_from(order)
      user.save_address_from(order) if order.save_address
      Result.new(status: :placed, order:, removed:)
    end

    private

    attr_reader :cart, :user, :params
  end
end
