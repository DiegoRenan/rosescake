import { Controller } from "@hotwired/stimulus"

// Creates a related record (an ingredient category) from inside another form
// without leaving it: a <dialog> holds a small form posted over Turbo Stream.
// On success the server re-renders the parent form's field with the new record
// selected and sends the dialog form back marked `data-saved`, which is the cue
// to close. On error the form comes back with its messages and the dialog stays.
export default class extends Controller {
  static targets = ["dialog", "form", "input", "field"]

  open() {
    this.dialogTarget.showModal()
    this.inputTarget.focus()
  }

  close() {
    this.dialogTarget.close()
  }

  formTargetConnected(form) {
    if (!this.hasDialogTarget || !this.dialogTarget.open) return

    if (form.dataset.saved === "true") {
      this.dialogTarget.close()
      if (this.hasFieldTarget) this.fieldTarget.focus()
    } else {
      this.inputTarget.focus()
    }
  }
}
