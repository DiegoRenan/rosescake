RSpec.configure do |config|
  # `perform_enqueued_jobs` / `have_enqueued_job` for the specs that drive a job
  # directly. The adapter is swapped to :test so nothing reaches the real queue.
  config.include ActiveJob::TestHelper

  config.around do |example|
    original = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
    ActiveJob::Base.queue_adapter = original
  end
end
