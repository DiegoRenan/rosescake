require "rails_helper"

RSpec.describe RefreshesAdminDashboard do
  def refresh_broadcast
    have_broadcasted_to("admin_dashboard").with(a_string_including('action="refresh"'))
  end

  %i[category product order inquiry].each do |factory|
    describe "a #{factory}" do
      it "refreshes the dashboard when created" do
        expect { create(factory) }.to refresh_broadcast.at_least(:once)
      end

      it "refreshes the dashboard when destroyed" do
        record = create(factory)

        expect { record.destroy! }.to refresh_broadcast.at_least(:once)
      end
    end
  end

  it "refreshes the dashboard when an order changes status" do
    order = create(:order)

    expect { order.update!(status: "completed") }.to refresh_broadcast
  end

  # Both write with `update_columns`, which runs no callbacks.
  it "refreshes the dashboard when a product is archived or restored" do
    product = create(:product)

    expect { product.archive! }.to refresh_broadcast
    expect { product.restore! }.to refresh_broadcast
  end

  it "does not broadcast a record that was rolled back" do
    expect do
      Order.transaction do
        create(:order)
        raise ActiveRecord::Rollback
      end
    end.not_to have_broadcasted_to("admin_dashboard")
  end

  # The record is already committed: a cable outage must not turn a placed order
  # into an error page.
  it "saves the record and reports the error when the broadcast fails" do
    allow(Turbo::StreamsChannel).to receive(:broadcast_refresh_to).and_raise(IOError, "cable down")
    allow(Rails.error).to receive(:report)

    expect { create(:order) }.to change(Order, :count).by(1)
    expect(Rails.error).to have_received(:report).with(an_instance_of(IOError), handled: true).at_least(:once)
  end
end
