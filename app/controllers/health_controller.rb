# GET /up, used by the Kamal proxy health check. Inherits from ActionController::API so
# none of the shop's filters (session, cart, authentication) run on it.
class HealthController < ActionController::API
  def show
    render json: {
      status: "up",
      version: Rosescake::VERSION,
      # Git SHA of the deployed image, which Kamal sets in every app container.
      revision: ENV.fetch("KAMAL_VERSION", nil)
    }
  end
end
