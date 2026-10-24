import { Controller } from "@hotwired/stimulus"

// Closes a <details> menu (a calendar day's choices) on an outside click or Esc,
// and leaves only one open: opening another day's menu is an outside click here.
export default class extends Controller {
  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  close() {
    this.element.removeAttribute("open")
  }
}
