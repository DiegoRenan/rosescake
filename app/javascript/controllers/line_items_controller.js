import { Controller } from "@hotwired/stimulus"

// Repeatable lines in a form (the products of a new order): "Adicionar item"
// appends a copy of the <template> row, whose field names and ids carry
// NEW_INDEX, swapped for a unique number. Removing the only line swaps it for a
// fresh one, so the form always has one to fill.
export default class extends Controller {
  static targets = ["list", "template", "line"]

  add() {
    const html = this.templateTarget.innerHTML.replaceAll("NEW_INDEX", Date.now().toString())
    this.listTarget.insertAdjacentHTML("beforeend", html)
  }

  remove(event) {
    event.currentTarget.closest("[data-line-items-target='line']").remove()
    if (this.lineTargets.length === 0) this.add()
  }
}
