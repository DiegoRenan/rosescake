import { Controller } from "@hotwired/stimulus"

// Product form: the weight range only matters for a product sold by the kg,
// and the unit and minimum quantity only for one sold by the unit. Without
// JavaScript every field shows and the model ignores the ones that do not apply.
export default class extends Controller {
  static targets = ["select", "weight", "unit"]

  connect() {
    this.toggle()
  }

  toggle() {
    const byWeight = this.selectTarget.value === "weight"
    this.weightTargets.forEach((element) => { element.hidden = !byWeight })
    this.unitTargets.forEach((element) => { element.hidden = byWeight })
  }
}
