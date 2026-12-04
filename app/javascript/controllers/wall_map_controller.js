import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hold", "selection"]

  select(event) {
    event.preventDefault()
    const key = event.currentTarget.dataset.holdKey
    this.holdTargets.forEach((hold) => {
      const selected = hold.dataset.holdKey === key
      hold.classList.toggle("is-selected", selected)
      hold.setAttribute("aria-pressed", String(selected))
    })
    this.selectionTarget.textContent = `Selected hold: ${key}`
  }

}
