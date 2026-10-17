import { Controller } from "@hotwired/stimulus"

// The simulation's print sheet: every amount is a field while editing.
// Confirming copies each field into the text beside it, shows the sheet as it
// will print and opens the browser's print; "editar" brings the fields back.
// Printing with Ctrl+P before confirming copies the fields all the same.
// Fields and outputs are rendered in pairs, so they match by position.
export default class extends Controller {
  static targets = ["field", "output", "editActions", "printActions"]

  confirm() {
    this.copy()
    this.toggle(true)
    this.print()
  }

  copy() {
    this.fieldTargets.forEach((field, index) => {
      this.outputTargets[index].textContent = field.value.trim() || "—"
    })
  }

  edit() {
    this.toggle(false)
    this.fieldTargets[0]?.focus()
  }

  print() {
    window.print()
  }

  toggle(confirmed) {
    this.fieldTargets.forEach((field) => field.classList.toggle("hidden", confirmed))
    this.outputTargets.forEach((output) => output.classList.toggle("hidden", !confirmed))
    this.editActionsTargets.forEach((element) => element.classList.toggle("hidden", confirmed))
    this.printActionsTargets.forEach((element) => {
      element.classList.toggle("hidden", !confirmed)
      element.classList.toggle("flex", confirmed)
    })
  }
}
