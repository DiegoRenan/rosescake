import { Controller } from "@hotwired/stimulus"

// Fills the delivery address from the CEP, through ViaCEP. City and state are
// locked while they come from the lookup; when the CEP is not found or ViaCEP
// cannot be reached they unlock, so the customer can still type them. The
// server validates the result either way (Order, Address).
//
// At checkout, "Usar um endereço salvo" fills every field from one of the
// customer's addresses instead (`choose`).
export default class extends Controller {
  static targets = ["zip", "street", "number", "neighborhood", "city", "state", "message", "instructions"]

  connect() {
    this.format()
    // Back with errors and an address the lookup never filled: let it be typed.
    if (this.zipDigits.length === 8 && !this.cityTarget.value) this.unlock()
  }

  // On input: "12345678" shows as "12345-678", and the eighth digit looks it up.
  input() {
    this.format()
    if (this.zipDigits.length === 8 && this.zipDigits !== this.lastLookup) this.lookup()
  }

  // A saved address was picked: its fields, by their `data-address-field`.
  choose(event) {
    const json = event.target.selectedOptions[0]?.dataset.address
    if (!json) return

    const address = JSON.parse(json)
    for (const [name, value] of Object.entries(address)) {
      const input = this.element.querySelector(`[data-address-field="${name}"]`)
      if (input) input.value = value ?? ""
    }
    this.format()
    this.lastLookup = this.zipDigits
    this.lock()
    this.say("")
    if (address.instructions) this.instructionsTarget.open = true
  }

  async lookup() {
    const zip = this.lastLookup = this.zipDigits
    this.say("Buscando o endereço…")

    try {
      const response = await fetch(`https://viacep.com.br/ws/${zip}/json/`)
      if (!response.ok) throw new Error(response.status)
      const address = await response.json()
      if (zip !== this.zipDigits) return // typed another CEP meanwhile

      if (address.erro) {
        this.unlock()
        this.say("CEP não encontrado. Confira o número ou preencha o endereço.")
        return
      }

      // CEPs of a whole small town come without street or neighbourhood: keep
      // what was typed rather than blanking it.
      if (address.logradouro) this.streetTarget.value = address.logradouro
      if (address.bairro) this.neighborhoodTarget.value = address.bairro
      this.cityTarget.value = address.localidade
      this.stateTarget.value = address.uf
      this.lock()
      this.say("")
      ;(this.streetTarget.value ? this.numberTarget : this.streetTarget).focus()
    } catch {
      this.unlock()
      this.say("Não foi possível buscar o CEP agora. Preencha o endereço.")
    }
  }

  format() {
    const digits = this.zipDigits
    this.zipTarget.value = digits.length > 5 ? `${digits.slice(0, 5)}-${digits.slice(5)}` : digits
  }

  lock() {
    for (const field of [this.cityTarget, this.stateTarget]) field.readOnly = true
  }

  unlock() {
    for (const field of [this.cityTarget, this.stateTarget]) field.readOnly = false
  }

  say(text) {
    this.messageTarget.textContent = text
  }

  get zipDigits() {
    return this.zipTarget.value.replace(/\D/g, "").slice(0, 8)
  }
}
