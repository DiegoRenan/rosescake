# The admin lists on a phone: one card per record, with a tinted foot that shows
# where it ends. From md up the same lists are tables (or rows) inside one box.
module AdminListHelper
  CARD = "relative overflow-hidden rounded-2xl border border-stone-300 bg-surface p-4 shadow-sm " \
         "active:bg-rose-50 transition-colors".freeze

  CARD_FOOT = "flex items-center justify-between min-h-12 -mx-4 -mb-4 mt-3 px-4 py-1 " \
              "border-t border-rose-200 bg-rose-50".freeze

  # The box around a list: only from md up while there are cards; always around
  # the "nothing here" message.
  def admin_list_box_class(any)
    return "md:bg-surface md:rounded-2xl md:border md:border-stone-200 md:overflow-hidden" if any

    "bg-surface rounded-2xl border border-stone-200"
  end
end
