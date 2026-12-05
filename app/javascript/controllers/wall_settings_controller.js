import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["drawer", "backdrop", "toggle"]

  connect() {
    this.onKeydown = (event) => { if (event.key === "Escape") this.close() }
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
  }

  open() {
    if (this.element.classList.contains("is-polygon-editing")) return
    if (this.toggleTarget.getAttribute("aria-expanded") === "true") return this.close()
    this.dispatch("open")
    this.drawerTarget.classList.add("is-open")
    this.drawerTarget.inert = false
    this.drawerTarget.setAttribute("aria-hidden", "false")
    this.toggleTarget.setAttribute("aria-expanded", "true")
    this.backdropTarget.hidden = false
    if (!this.isMobileDrawer()) this.drawerTarget.querySelector("input[name='wall[name]']")?.focus()
  }

  close() {
    if (this.toggleTarget.getAttribute("aria-expanded") !== "true") return
    this.drawerTarget.classList.remove("is-open")
    this.drawerTarget.inert = true
    this.drawerTarget.setAttribute("aria-hidden", "true")
    this.toggleTarget.setAttribute("aria-expanded", "false")
    this.backdropTarget.hidden = true
    if (!this.isMobileDrawer()) this.toggleTarget.focus()
  }

  isMobileDrawer() {
    return typeof window !== "undefined" && window.matchMedia("(max-width: 640px)").matches
  }
}
