import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["quantity"]

  increment() {
    const input = this.quantityTarget
    input.value = parseInt(input.value) + parseInt(input.dataset.stepValue || 1)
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
