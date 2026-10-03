import { Controller } from "@hotwired/stimulus"

// Narrows a unit select to what fits the item chosen next to it. Each item
// option says its own unit (data-unit) and whether household measures apply to
// it (data-measures); each unit option says its dimension (data-dimension, or
// "kitchen" for a household measure). Picking an item keeps only the units of
// its dimension and selects its own unit, so a recipe in "porção" or milk in
// litres no longer starts at "kg". The server still validates the pair.
export default class extends Controller {
  static targets = ["item", "unit"]

  connect() {
    this.allUnits = Array.from(this.unitTarget.children, (child) => child.cloneNode(true))
    // A re-rendered form keeps the unit as typed, even one that does not fit:
    // the error next to it is about that unit.
    this.narrow({ keep: this.unitTarget.value })
  }

  // The item changed: offer its units and start at its own.
  pick() {
    this.narrow()
    const unit = this.chosenItem?.dataset.unit
    if (unit && this.unitTarget.querySelector(`option[value="${CSS.escape(unit)}"]`)) {
      this.unitTarget.value = unit
    }
  }

  // private

  narrow({ keep } = {}) {
    const item = this.chosenItem
    const dimension = item && this.dimensionOf(item.dataset.unit)
    const measures = item?.dataset.measures === "true"
    const fits = (option) =>
      !dimension ||
      option.value === keep ||
      option.dataset.dimension === dimension ||
      (measures && option.dataset.dimension === "kitchen")

    const current = this.unitTarget.value
    const children = this.allUnits.flatMap((child) => {
      if (child.tagName !== "OPTGROUP") return fits(child) ? [ child.cloneNode(true) ] : []

      const options = Array.from(child.children).filter(fits)
      if (options.length === 0) return []

      const group = child.cloneNode(false)
      group.append(...options.map((option) => option.cloneNode(true)))
      return [ group ]
    })

    this.unitTarget.replaceChildren(...children)
    if (this.unitTarget.querySelector(`option[value="${CSS.escape(current)}"]`)) this.unitTarget.value = current
  }

  dimensionOf(unit) {
    if (!unit) return null

    for (const child of this.allUnits) {
      const options = child.tagName === "OPTGROUP" ? Array.from(child.children) : [ child ]
      const match = options.find((option) => option.value === unit)
      if (match) return match.dataset.dimension
    }
    return null
  }

  get chosenItem() {
    const option = this.itemTarget.selectedOptions[0]
    return option && option.value ? option : null
  }
}
