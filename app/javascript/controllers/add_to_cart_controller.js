import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["quantity"]

  increment() {
    const input = this.quantityTarget
    input.value = parseInt(input.value) + parseInt(input.dataset.stepValue || 1)
  }

  // The cart answers with Turbo Streams that change nothing near the button,
  // so open the drawer to show the item went in.
  added(event) {
    if (event.detail.success) this.dispatch("added")
  }

  decrement() {
    const input = this.quantityTarget
    const min = parseInt(input.dataset.minValue || 1)
    const current = parseInt(input.value)
    if (current > min) {
      input.value = current - parseInt(input.dataset.stepValue || 1)
    }
  }
}
