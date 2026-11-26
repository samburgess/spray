import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "image", "empty"]

  show() {
    const [file] = this.inputTarget.files
    if (!file) return

    this.imageTarget.src = URL.createObjectURL(file)
    this.imageTarget.classList.remove("hidden")
    this.emptyTarget.classList.add("hidden")
  }
}
