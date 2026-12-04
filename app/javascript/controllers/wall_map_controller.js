import { Controller } from "@hotwired/stimulus"

const ROLE_KEYS = {
  start: "start_hold_ids",
  finish: "finish_hold_ids",
  feet: "feet_only_hold_ids"
}

export default class extends Controller {
  static targets = [
    "hold", "selection", "outlinesToggle", "backdrop", "listDrawer", "addDrawer", "listToggle", "addToggle",
    "list", "listCount", "nameFilter", "gradeFilter", "submitterFilter", "sort",
    "form", "nameInput", "gradeInput", "formError", "saveButton",
    "roleButton", "startCount", "finishCount", "feetCount"
  ]

  static values = { bouldersUrl: String }

  connect() {
    this.boulders = []
    this.currentDrawer = null
    this.isComposing = false
    this.isSaving = false
    this.activeRole = "start"
    this.selectedBoulderId = null
    this.selectedHoldId = null
    this.draft = this.emptyDraft()
    this.onKeydown = (event) => { if (event.key === "Escape") this.closeDrawers() }
    document.addEventListener("keydown", this.onKeydown)
    this.renderRoleButtons()
    this.loadBoulders()
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
  }

  toggleOutlines() {
    const visible = this.element.classList.toggle("outlines-hidden") === false
    this.outlinesToggleTarget.setAttribute("aria-pressed", String(visible))
    this.outlinesToggleTarget.textContent = visible ? "Hide outlines" : "Show outlines"
  }

  emptyDraft() {
    return { start_hold_ids: [], finish_hold_ids: [], feet_only_hold_ids: [] }
  }

  async loadBoulders() {
    try {
      const response = await fetch(this.bouldersUrlValue, { headers: { Accept: "application/json" } })
      if (!response.ok) throw new Error("Could not load boulders.")
      this.boulders = await response.json()
      this.renderSubmitters()
      this.renderList()
    } catch (error) {
      this.listCountTarget.textContent = "Unavailable"
      this.listTarget.textContent = error.message
    }
  }

  openList() {
    if (this.currentDrawer === "list") return this.closeDrawers()
    if (this.isComposing) this.discardDraft()
    this.showDrawer("list")
    this.nameFilterTarget.focus()
    this.loadBoulders()
  }

  openAdd() {
    if (this.currentDrawer === "add") return this.closeDrawers()
    if (!this.isComposing) {
      this.draft = this.emptyDraft()
      this.activeRole = "start"
      this.selectedBoulderId = null
      this.selectedHoldId = null
      this.isComposing = true
      this.renderHolds()
      this.renderList()
      this.renderRoleButtons()
    }
    this.showDrawer("add")
    this.nameInputTarget.focus()
  }

  closeDrawers() {
    this.showDrawer(null)
  }

  showDrawer(name) {
    this.currentDrawer = name
    const listOpen = name === "list"
    const addOpen = name === "add"
    this.listDrawerTarget.classList.toggle("is-open", listOpen)
    this.addDrawerTarget.classList.toggle("is-open", addOpen)
    this.listDrawerTarget.inert = !listOpen
    this.addDrawerTarget.inert = !addOpen
    this.listDrawerTarget.setAttribute("aria-hidden", String(!listOpen))
    this.addDrawerTarget.setAttribute("aria-hidden", String(!addOpen))
    this.listToggleTarget.setAttribute("aria-expanded", String(listOpen))
    this.addToggleTarget.setAttribute("aria-expanded", String(addOpen))
    this.backdropTarget.hidden = !listOpen
  }

  cancelDraft() {
    this.discardDraft()
    this.closeDrawers()
    this.addToggleTarget.focus()
  }

  discardDraft() {
    this.isComposing = false
    this.draft = this.emptyDraft()
    this.selectedBoulderId = null
    this.selectedHoldId = null
    this.formTarget.reset()
    this.clearFormError()
    this.renderHolds()
    this.renderRoleButtons()
    this.renderList()
  }

  setRole(event) {
    this.activeRole = event.currentTarget.dataset.role
    this.renderRoleButtons()
  }

  select(event) {
    event.preventDefault()
    const key = event.currentTarget.dataset.holdKey

    if (this.isComposing) {
      const roleKey = ROLE_KEYS[this.activeRole]
      const wasSelected = this.draft[roleKey].includes(key)
      Object.values(ROLE_KEYS).forEach((field) => {
        this.draft[field] = this.draft[field].filter((id) => id !== key)
      })
      if (!wasSelected) this.draft[roleKey].push(key)
      this.renderRoleButtons()
    } else {
      this.selectedBoulderId = null
      this.selectedHoldId = key
      this.renderList()
    }

    this.selectionTarget.textContent = "Hold " + key
    this.renderHolds()
  }

  renderRoleButtons() {
    this.roleButtonTargets.forEach((button) => {
      const active = button.dataset.role === this.activeRole
      button.classList.toggle("is-active", active)
      button.setAttribute("aria-pressed", String(active))
    })
    this.startCountTarget.textContent = this.draft.start_hold_ids.length
    this.finishCountTarget.textContent = this.draft.finish_hold_ids.length
    this.feetCountTarget.textContent = this.draft.feet_only_hold_ids.length
    this.saveButtonTarget.disabled = this.draft.start_hold_ids.length === 0 || this.isSaving
  }

  renderHolds() {
    this.element.classList.toggle("is-composing", this.isComposing)
    const selected = this.boulders.find((boulder) => boulder.id === this.selectedBoulderId)
    const roles = this.isComposing ? this.draft : selected
    const starts = new Set(roles?.start_hold_ids || [])
    const finishes = new Set(roles?.finish_hold_ids || [])
    const feet = new Set(roles?.feet_only_hold_ids || [])

    this.holdTargets.forEach((hold) => {
      const key = hold.dataset.holdKey
      hold.classList.toggle("is-start", starts.has(key))
      hold.classList.toggle("is-finish", finishes.has(key))
      hold.classList.toggle("is-feet", feet.has(key))
      const individuallySelected = !roles && this.selectedHoldId === key
      hold.classList.toggle("is-selected", individuallySelected)
      hold.setAttribute("aria-pressed", String(individuallySelected))
    })
  }

  renderSubmitters() {
    const previous = this.submitterFilterTarget.value
    const names = [...new Set(this.boulders.map((boulder) => boulder.submitter))].sort((a, b) => a.localeCompare(b))
    const options = [new Option("Everyone", ""), ...names.map((name) => new Option(name, name))]
    this.submitterFilterTarget.replaceChildren(...options)
    this.submitterFilterTarget.value = names.includes(previous) ? previous : ""
  }

  renderList() {
    const search = this.nameFilterTarget.value.trim().toLocaleLowerCase()
    const grade = this.gradeFilterTarget.value
    const submitter = this.submitterFilterTarget.value
    const sort = this.sortTarget.value
    const filtered = this.boulders.filter((boulder) =>
      boulder.name.toLocaleLowerCase().includes(search) &&
      (!grade || boulder.grade === grade) &&
      (!submitter || boulder.submitter === submitter)
    )

    filtered.sort((a, b) => {
      if (sort === "grade_asc" || sort === "grade_desc") {
        const difference = Number(a.grade.slice(1)) - Number(b.grade.slice(1))
        if (difference) return sort === "grade_asc" ? difference : -difference
      }
      const dateDifference = a.created_at.localeCompare(b.created_at)
      return sort === "oldest" ? dateDifference : -dateDifference
    })

    const count = filtered.length + " " + (filtered.length === 1 ? "boulder" : "boulders")
    this.listCountTarget.textContent = count + (filtered.length === this.boulders.length ? "" : " of " + this.boulders.length)
    if (filtered.length === 0) {
      const empty = document.createElement("p")
      empty.className = "drawer-empty"
      empty.textContent = this.boulders.length ? "No boulders match these filters." : "No boulders yet. Use the + button to add the first one."
      this.listTarget.replaceChildren(empty)
    } else {
      this.listTarget.replaceChildren(...filtered.map((boulder) => this.boulderCard(boulder)))
    }
  }

  boulderCard(boulder) {
    const button = document.createElement("button")
    button.type = "button"
    button.className = "boulder-card"
    button.dataset.action = "wall-map#previewBoulder"
    button.dataset.boulderId = boulder.id
    button.setAttribute("aria-pressed", String(boulder.id === this.selectedBoulderId))

    const heading = document.createElement("span")
    heading.className = "boulder-card-heading"
    const name = document.createElement("strong")
    name.textContent = boulder.name
    const grade = document.createElement("span")
    grade.className = "boulder-grade"
    grade.textContent = boulder.grade
    heading.append(name, grade)

    const detail = document.createElement("span")
    detail.className = "boulder-card-detail"
    detail.textContent = boulder.submitter + " · " + new Date(boulder.created_at).toLocaleDateString()

    const holds = document.createElement("span")
    holds.className = "boulder-card-holds"
    holds.textContent = boulder.start_hold_ids.length + " start · " + boulder.finish_hold_ids.length + " finish · " + boulder.feet_only_hold_ids.length + " feet only"

    button.append(heading, detail, holds)
    return button
  }

  previewBoulder(event) {
    this.selectedBoulderId = Number(event.currentTarget.dataset.boulderId)
    this.selectedHoldId = null
    const selected = this.boulders.find((boulder) => boulder.id === this.selectedBoulderId)
    this.selectionTarget.textContent = "Selected boulder: " + selected.name
    this.renderHolds()
    this.renderList()
    this.closeDrawers()
  }

  clearFormError() {
    this.formErrorTarget.hidden = true
    this.formErrorTarget.textContent = ""
  }

  showFormError(message) {
    this.formErrorTarget.textContent = message
    this.formErrorTarget.hidden = false
  }

  async saveBoulder(event) {
    event.preventDefault()
    this.clearFormError()
    if (this.draft.start_hold_ids.length === 0) {
      this.showFormError("Select at least one start hold.")
      return
    }
    if (!this.formTarget.reportValidity()) return

    this.isSaving = true
    this.renderRoleButtons()
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    const body = {
      boulder: {
        name: this.nameInputTarget.value.trim(),
        grade: this.gradeInputTarget.value,
        ...this.draft
      }
    }

    try {
      const response = await fetch(this.bouldersUrlValue, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": token },
        body: JSON.stringify(body)
      })
      const result = await response.json()
      if (!response.ok) throw new Error(result.errors?.join(" ") || "Could not save boulder.")

      this.boulders.unshift(result)
      this.discardDraft()
      this.selectedBoulderId = result.id
      this.renderSubmitters()
      this.renderList()
      this.renderHolds()
      this.selectionTarget.textContent = "Saved boulder: " + result.name
      this.closeDrawers()
      this.addToggleTarget.focus()
    } catch (error) {
      this.showFormError(error.message)
    } finally {
      this.isSaving = false
      this.renderRoleButtons()
    }
  }
}
