# Keeps the admin dashboard's boards current in the browser: whenever one of
# these records is committed, every open dashboard is told to reload itself
# (a Turbo page refresh, morphed in place).
module RefreshesAdminDashboard
  extend ActiveSupport::Concern

  STREAM = "admin_dashboard"

  included do
    after_commit :refresh_admin_dashboard
  end

  private

  # Broadcast here and now, not through a job: in development the cable adapter
  # is `async`, which only reaches browsers from the web process itself.
  def refresh_admin_dashboard
    Turbo::StreamsChannel.broadcast_refresh_to(STREAM)
  rescue StandardError => error
    # The record is already saved; a stale dashboard must not fail the request.
    Rails.error.report(error, handled: true)
  end
end
