import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["image", "status", "message"]

  connect() {
    // Cached images may finish before Stimulus connects.
    if (this.imageTarget.complete) {
      if (this.imageTarget.naturalWidth > 0) this.loaded()
      else this.failed()
    }
  }

  loaded() {
    this.element.classList.remove("is-image-loading")
    this.statusTarget.hidden = true
  }

  failed() {
    this.element.classList.remove("is-image-loading")
    this.element.classList.add("is-image-error")
    this.statusTarget.querySelector(".loading-spinner").hidden = true
    this.messageTarget.textContent = "Wall image could not be loaded."
  }
}
