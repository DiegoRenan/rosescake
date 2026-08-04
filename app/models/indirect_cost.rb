class IndirectCost < ApplicationRecord
  # The two percentage kinds are deliberately separate. Gas or packaging as a
  # share of production cost is one thing; taxes and card fees are a share of
  # the *selling price*, which is what makes the pricing formula in
  # Costing::OrderCost solve for the price instead of just adding to the cost.
  KINDS = %w[per_order per_person percentage_of_cost percentage_of_price].freeze
  PERCENTAGE_KINDS = %w[percentage_of_cost percentage_of_price].freeze

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :kind, inclusion: { in: KINDS }
  validates :value, numericality: { greater_than_or_equal_to: 0 }
  validates :value, numericality: { less_than_or_equal_to: 100 }, if: :percentage?

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :per_order, -> { where(kind: "per_order") }
  scope :per_person, -> { where(kind: "per_person") }
  scope :percentage_of_cost, -> { where(kind: "percentage_of_cost") }
  scope :percentage_of_price, -> { where(kind: "percentage_of_price") }

  def percentage?
    kind.in?(PERCENTAGE_KINDS)
  end

  def kind_label
    I18n.t("costs.indirect_cost.kind.#{kind}", default: kind.humanize)
  end
end
