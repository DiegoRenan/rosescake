import { Controller } from "@hotwired/stimulus"

// Product sold by the kg: shows the approximate total for the weight picked,
// on the line and on the button. The price per kg comes from the server; the
// cart recomputes it there, so this is only what the customer reads.
export default class extends Controller {
  static targets = ["weight", "total", "button"]
  static values = { price: Number }

  connect() {
    this.update()
  }

  update() {
    const kg = parseFloat(this.weightTarget.value)
    const total = kg > 0 ? this.priceValue * kg : 0
    const money = total.toLocaleString("pt-BR", { style: "currency", currency: "BRL" })

    this.totalTarget.textContent = kg > 0 ? money : "—"
    this.buttonTarget.textContent = kg > 0 ? `Adicionar · ${money}` : "Adicionar"
  }
}
