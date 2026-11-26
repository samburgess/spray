import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hold", "question"]

  select(event) {
    this.activate(event.currentTarget.dataset.holdKey)
  }

  selectFromList(event) {
    const key = event.currentTarget.dataset.holdKey
    this.activate(key)
    this.holdTargets.find((hold) => hold.dataset.holdKey === key)?.scrollIntoView({ behavior: "smooth", block: "center" })
  }

  activate(key) {
    this.holdTargets.forEach((hold) => hold.classList.toggle("is-selected", hold.dataset.holdKey === key))
    this.questionTargets.forEach((question) => question.classList.toggle("is-selected", question.dataset.holdKey === key))
  }
}
