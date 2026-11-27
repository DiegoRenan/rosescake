# The admin lists on a phone: one card per record, with a tinted foot that shows
# where it ends. From md up the same lists are tables (or rows) inside one box.
module AdminListHelper
  CARD = "relative overflow-hidden rounded-2xl border border-stone-300 bg-surface p-4 shadow-sm " \
         "active:bg-rose-50 transition-colors".freeze

  CARD_FOOT = "flex items-center justify-between min-h-12 -mx-4 -mb-4 mt-3 px-4 py-1 " \
              "border-t border-rose-200 bg-rose-50".freeze

  # The composition of a recipe or a product: below xl, where its columns don't
  # fit, each line is a card; from xl up, a table row. One markup for both.
  COMPOSITION_BODY = "block xl:table-row-group space-y-4 px-3 pb-4 xl:space-y-0 xl:p-0 " \
                     "xl:divide-y xl:divide-stone-100".freeze

  COMPOSITION_ROW = "grid grid-cols-2 xl:table-row rounded-xl border border-stone-300 bg-surface shadow-sm " \
                    "xl:rounded-none xl:border-0 xl:bg-transparent xl:shadow-none".freeze

  # The card's tinted foot, holding "Remover".
  COMPOSITION_FOOT = "block xl:table-cell col-span-2 px-2 text-right whitespace-nowrap rounded-b-xl border-t " \
                     "border-rose-200 bg-rose-50 xl:rounded-none xl:border-t-0 xl:bg-transparent xl:px-5 xl:py-3".freeze

  # The box around a list: only from md up while there are cards; always around
  # the "nothing here" message.
  def admin_list_box_class(any)
    return "md:bg-surface md:rounded-2xl md:border md:border-stone-200 md:overflow-hidden" if any

    "bg-surface rounded-2xl border border-stone-200"
  end
end
