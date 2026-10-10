# The costing-maturity enum shared by Recipe and Product, plus the one grouping
# the enum cannot generate: everything that is not `complete`.
#
# `status` is deliberately not `active`. `active` decides whether the shop shows
# the record; this only says whether its cost can be trusted.
module CostingStatus
  extend ActiveSupport::Concern

  STATUSES = %w[complete incomplete review].freeze
  # What the dashboard counts and the index filters offer. Ordered most urgent
  # first, which is the order the attention panel lists them in.
  ATTENTION_STATUSES = %w[incomplete review].freeze

  included do
    # No `default:` here: each table's column default decides. A recipe starts
    # `incomplete` (nothing behind its cost yet), a product `complete`.
    enum :status, STATUSES.index_by(&:itself), validate: true

    # Anything whose costing the admin still has to deal with.
    scope :needs_attention, -> { where(status: ATTENTION_STATUSES) }
  end

  # Translated label for the badge and the filter tabs. Keyed by model so Recipe
  # ("Completa") and Product ("Completo") can differ in gender.
  def status_label
    I18n.t("costs.#{self.class.name.underscore}.status.#{status}", default: status.humanize)
  end

  class_methods do
    # `nil` and anything unrecognised mean "no filter" — a bad `?status=` in the
    # URL falls back to the full list rather than erroring or showing nothing.
    def filtered_by_status(status)
      status.presence_in(STATUSES) ? where(status: status) : all
    end
  end
end
