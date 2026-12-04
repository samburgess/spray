import { Controller } from "@hotwired/stimulus"

const ROLE_KEYS = {
  start: "start_hold_ids",
  handFoot: "hand_foot_hold_ids",
  finish: "finish_hold_ids",
  feet: "feet_only_hold_ids"
}

export default class extends Controller {
  static targets = [
    "hold", "selection", "outlinesToggle", "backdrop", "listDrawer", "addDrawer", "listToggle", "addToggle",
    "list", "listCount", "nameFilter", "gradeFilter", "submitterFilter", "sort",
    "form", "nameInput", "gradeInput", "formError", "saveButton",
    "roleButton", "startCount", "finishCount", "feetCount",
    "typeButton", "composeTypeButton", "listTitle", "feetModeInput", "feetHint",
    "nameLabel", "gradeLabel", "gradePrompt"
  ]

  static values = { bouldersUrl: String, circuitsUrl: String, boulderGrades: Array, circuitGrades: Array }

  connect() {
    this.routeType = "boulder"
    this.collections = { boulder: [], circuit: [] }
    this.loadErrors = {}
    this.loadVersions = { boulder: 0, circuit: 0 }
    this.currentDrawer = null
    this.isComposing = false
    this.isSaving = false
    this.editingRouteId = null
    this.activeRole = null
    this.selectedRouteId = null
    this.selectedHoldId = null
    this.draft = this.emptyDraft()
    this.onKeydown = (event) => { if (event.key === "Escape") this.closeDrawers() }
    document.addEventListener("keydown", this.onKeydown)
    this.renderRoleButtons()
    this.renderType()
    this.loadRoutes()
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
    return { feet_mode: "set", start_hold_ids: [], hand_foot_hold_ids: [], finish_hold_ids: [], feet_only_hold_ids: [] }
  }

  get routes() {
    return this.collections[this.routeType]
  }

  routesUrl(type) {
    return type === "circuit" ? this.circuitsUrlValue : this.bouldersUrlValue
  }

  get grades() {
    return this.routeType === "circuit" ? this.circuitGradesValue : this.boulderGradesValue
  }

  async loadRoutes() {
    await Promise.all(["boulder", "circuit"].map(async (type) => {
      const version = ++this.loadVersions[type]
      try {
        const response = await fetch(this.routesUrl(type), { headers: { Accept: "application/json" } })
        if (!response.ok) throw new Error("Could not load " + type + "s.")
        const routes = await response.json()
        if (version !== this.loadVersions[type]) return
        this.collections[type] = routes
        delete this.loadErrors[type]
      } catch (error) {
        if (version !== this.loadVersions[type]) return
        this.loadErrors[type] = error.message
      }
      if (type === this.routeType) {
        this.renderSubmitters()
        this.renderList()
        this.renderHolds()
      }
    }))
  }

  changeType(event) {
    if (this.isSaving || this.editingRouteId) return
    const type = event.currentTarget.dataset.routeType || event.currentTarget.value
    if (!["boulder", "circuit"].includes(type) || type === this.routeType) return
    if (this.currentDrawer === "list" && this.isComposing) this.discardDraft()
    this.routeType = type
    this.selectedRouteId = null
    this.selectedHoldId = null
    this.nameFilterTarget.value = ""
    this.gradeFilterTarget.value = ""
    this.submitterFilterTarget.value = ""
    this.renderType()
    this.renderSubmitters()
    this.renderList()
    this.renderHolds()
    this.clearFormError()
  }

  renderType() {
    const title = this.routeType === "circuit" ? "Circuits" : "Boulders"
    this.listTitleTarget.textContent = title
    this.listDrawerTarget.setAttribute("aria-label", title)
    this.nameFilterTarget.placeholder = "Search " + title.toLowerCase()
    const action = this.editingRouteId ? "Edit " : "Add "
    this.addDrawerTarget.setAttribute("aria-label", action + this.routeType)
    this.saveButtonTarget.textContent = this.editingRouteId ? "Save changes" : "Save " + this.routeType
    this.nameLabelTarget.textContent = this.routeType[0].toUpperCase() + this.routeType.slice(1) + " name"
    this.nameInputTarget.placeholder = "Name this " + this.routeType
    this.gradeLabelTarget.textContent = this.routeType[0].toUpperCase() + this.routeType.slice(1) + " grade"
    this.gradePromptTarget.textContent = "Choose " + this.routeType + " grade"
    const selectedGrade = this.gradeInputTarget.value
    this.gradeInputTarget.replaceChildren(this.gradePromptTarget, ...this.grades.map((grade) => new Option(grade, grade)))
    this.gradeInputTarget.value = this.grades.includes(selectedGrade) ? selectedGrade : ""
    const selectedFilter = this.gradeFilterTarget.value
    this.gradeFilterTarget.replaceChildren(new Option("All grades", ""), ...this.grades.map((grade) => new Option(grade, grade)))
    this.gradeFilterTarget.value = this.grades.includes(selectedFilter) ? selectedFilter : ""
    this.typeButtonTargets.forEach((button) => {
      button.setAttribute("aria-pressed", String(button.dataset.routeType === this.routeType))
    })
    this.composeTypeButtonTargets.forEach((button) => {
      const active = button.dataset.routeType === this.routeType
      button.setAttribute("aria-pressed", String(active))
    })
  }

  changeFeetMode() {
    if (this.isSaving) return
    this.draft.feet_mode = this.feetModeInputTarget.value
    if (this.draft.feet_mode === "open") {
      this.draft.feet_only_hold_ids = []
      if (this.activeRole === "feet") this.activeRole = null
    }
    this.renderRoleButtons()
    this.renderHolds()
  }

  openList() {
    if (this.isSaving) return
    if (this.currentDrawer === "list") return this.closeDrawers()
    if (this.isComposing) this.discardDraft()
    this.showDrawer("list")
    this.nameFilterTarget.focus()
    this.loadRoutes()
  }

  openAdd() {
    if (this.isSaving) return
    if (this.currentDrawer === "add") return this.closeDrawers()
    if (!this.isComposing) {
      this.draft = this.emptyDraft()
      this.activeRole = null
      this.selectedRouteId = null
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
    if (name) this.dispatch("drawer-open")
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
    if (this.isSaving) return
    this.discardDraft()
    this.closeDrawers()
    this.addToggleTarget.focus()
  }

  discardDraft() {
    this.isComposing = false
    this.editingRouteId = null
    this.activeRole = null
    this.draft = this.emptyDraft()
    this.selectedRouteId = null
    this.selectedHoldId = null
    this.formTarget.reset()
    this.renderType()
    this.clearFormError()
    this.renderHolds()
    this.renderRoleButtons()
    this.renderList()
  }

  setRole(event) {
    if (this.isSaving || (event.currentTarget.dataset.role === "feet" && this.draft.feet_mode === "open")) return
    const role = event.currentTarget.dataset.role
    this.activeRole = this.activeRole === role ? null : role
    this.renderRoleButtons()
  }

  select(event) {
    event.preventDefault()
    if (this.isSaving) return
    const key = event.currentTarget.dataset.holdKey

    if (this.isComposing) {
      if (this.activeRole === "feet" && this.draft.feet_mode === "open") return
      const roleKey = ROLE_KEYS[this.activeRole || "handFoot"]
      const wasSelected = this.draft[roleKey].includes(key)
      Object.values(ROLE_KEYS).forEach((field) => {
        this.draft[field] = this.draft[field].filter((id) => id !== key)
      })
      if (!wasSelected) this.draft[roleKey].push(key)
      this.renderRoleButtons()
    } else {
      this.selectedRouteId = null
      this.selectedHoldId = key
      this.renderList()
    }

    this.selectionTarget.textContent = "Hold " + key
    this.renderHolds()
  }

  renderRoleButtons() {
    this.roleButtonTargets.forEach((button) => {
      button.disabled = this.isSaving || (button.dataset.role === "feet" && this.draft.feet_mode === "open")
      const active = button.dataset.role === this.activeRole
      button.classList.toggle("is-active", active)
      button.setAttribute("aria-pressed", String(active))
    })
    this.composeTypeButtonTargets.forEach((button) => { button.disabled = this.isSaving || Boolean(this.editingRouteId) })
    this.feetModeInputTarget.disabled = this.isSaving
    this.feetModeInputTarget.value = this.draft.feet_mode
    this.feetHintTarget.textContent = this.draft.feet_mode === "open"
      ? "Open feet: use any hold for feet. Feet-only holds cannot be assigned."
      : "Set feet: use the selected holds for feet. Add feet-only holds if needed."
    this.startCountTarget.textContent = this.draft.start_hold_ids.length
    this.finishCountTarget.textContent = this.draft.finish_hold_ids.length
    this.feetCountTarget.textContent = this.draft.feet_only_hold_ids.length
    this.saveButtonTarget.disabled = this.draft.start_hold_ids.length === 0 || this.isSaving
  }

  renderHolds() {
    this.element.classList.toggle("is-composing", this.isComposing)
    const selected = this.routes.find((route) => route.id === this.selectedRouteId)
    const roles = this.isComposing ? this.draft : selected
    const starts = new Set(roles?.start_hold_ids || [])
    const handFeet = new Set(roles?.hand_foot_hold_ids || [])
    const finishes = new Set(roles?.finish_hold_ids || [])
    const feet = new Set(roles?.feet_only_hold_ids || [])

    this.holdTargets.forEach((hold) => {
      const key = hold.dataset.holdKey
      hold.classList.toggle("is-start", starts.has(key))
      hold.classList.toggle("is-hand-foot", handFeet.has(key))
      hold.classList.toggle("is-finish", finishes.has(key))
      hold.classList.toggle("is-feet", feet.has(key))
      const individuallySelected = !roles && this.selectedHoldId === key
      hold.classList.toggle("is-selected", individuallySelected)
      hold.setAttribute("aria-pressed", String(individuallySelected))
    })
  }

  renderSubmitters() {
    const previous = this.submitterFilterTarget.value
    const names = [...new Set(this.routes.map((route) => route.submitter))].sort((a, b) => a.localeCompare(b))
    const options = [new Option("Everyone", ""), ...names.map((name) => new Option(name, name))]
    this.submitterFilterTarget.replaceChildren(...options)
    this.submitterFilterTarget.value = names.includes(previous) ? previous : ""
  }

  renderList() {
    if (this.loadErrors[this.routeType]) {
      this.listCountTarget.textContent = "Unavailable"
      this.listTarget.textContent = this.loadErrors[this.routeType]
      return
    }
    const search = this.nameFilterTarget.value.trim().toLocaleLowerCase()
    const grade = this.gradeFilterTarget.value
    const submitter = this.submitterFilterTarget.value
    const sort = this.sortTarget.value
    const filtered = this.routes.filter((route) =>
      route.name.toLocaleLowerCase().includes(search) &&
      (!grade || route.grade === grade) &&
      (!submitter || route.submitter === submitter)
    )

    filtered.sort((a, b) => {
      if (sort === "grade_asc" || sort === "grade_desc") {
        const aGrade = this.grades.indexOf(a.grade)
        const bGrade = this.grades.indexOf(b.grade)
        if (aGrade === -1 && bGrade !== -1) return 1
        if (bGrade === -1 && aGrade !== -1) return -1
        const difference = aGrade - bGrade
        if (difference) return sort === "grade_asc" ? difference : -difference
      }
      const dateDifference = a.created_at.localeCompare(b.created_at)
      return sort === "oldest" ? dateDifference : -dateDifference
    })

    const count = filtered.length + " " + (this.routeType + (filtered.length === 1 ? "" : "s"))
    this.listCountTarget.textContent = count + (filtered.length === this.routes.length ? "" : " of " + this.routes.length)
    if (filtered.length === 0) {
      const empty = document.createElement("p")
      empty.className = "drawer-empty"
      empty.textContent = this.routes.length ? "No " + this.routeType + "s match these filters." : "No " + this.routeType + "s yet. Use the + button to add the first one."
      this.listTarget.replaceChildren(empty)
    } else {
      this.listTarget.replaceChildren(...filtered.map((route) => this.routeCard(route)))
    }
  }

  routeCard(route) {
    const button = document.createElement("button")
    button.type = "button"
    button.className = "route-card"
    button.dataset.action = "wall-map#previewRoute"
    button.dataset.routeId = route.id
    button.setAttribute("aria-pressed", String(route.id === this.selectedRouteId))

    const heading = document.createElement("span")
    heading.className = "route-card-heading"
    const name = document.createElement("strong")
    name.textContent = route.name
    const grade = document.createElement("span")
    grade.className = "route-grade"
    grade.textContent = route.grade
    heading.append(name, grade)

    const detail = document.createElement("span")
    detail.className = "route-card-detail"
    detail.textContent = route.submitter + " · " + new Date(route.created_at).toLocaleDateString()

    const holds = document.createElement("span")
    holds.className = "route-card-holds"
    holds.textContent = route.start_hold_ids.length + " start · " + (route.hand_foot_hold_ids || []).length + " hand/foot · " + route.finish_hold_ids.length + " finish · " + (route.feet_mode === "open" ? "Open feet" : "Set feet · " + route.feet_only_hold_ids.length + " feet only")

    button.append(heading, detail, holds)
    if (!route.editable) return button

    const row = document.createElement("div")
    row.className = "route-card-row"
    const edit = document.createElement("button")
    edit.type = "button"
    edit.className = "route-edit-button"
    edit.textContent = "Edit"
    edit.setAttribute("aria-label", "Edit " + route.name)
    edit.dataset.action = "wall-map#editRoute"
    edit.dataset.routeId = route.id
    row.append(button, edit)
    return row
  }

  editRoute(event) {
    if (this.isSaving) return
    const route = this.routes.find((route) => route.id === Number(event.currentTarget.dataset.routeId))
    if (!route?.editable) return

    this.editingRouteId = route.id
    this.isComposing = true
    this.selectedRouteId = route.id
    this.selectedHoldId = null
    this.activeRole = null
    this.draft = this.emptyDraft()
    this.draft.feet_mode = route.feet_mode
    Object.values(ROLE_KEYS).forEach((field) => { this.draft[field] = [...(route[field] || [])] })
    this.nameInputTarget.value = route.name
    this.gradeInputTarget.value = route.grade
    this.clearFormError()
    this.renderType()
    this.renderRoleButtons()
    this.renderHolds()
    this.renderList()
    this.showDrawer("add")
    this.nameInputTarget.focus()
  }

  previewRoute(event) {
    const routeId = Number(event.currentTarget.dataset.routeId)
    this.selectedRouteId = this.selectedRouteId === routeId ? null : routeId
    this.selectedHoldId = null
    const selected = this.routes.find((route) => route.id === this.selectedRouteId)
    this.selectionTarget.textContent = selected ? "Selected " + this.routeType + ": " + selected.name : "No hold selected."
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

  async saveRoute(event) {
    event.preventDefault()
    if (this.isSaving) return
    this.clearFormError()
    if (this.draft.start_hold_ids.length === 0) {
      this.showFormError("Select at least one start hold.")
      return
    }
    if (!this.formTarget.reportValidity()) return

    this.isSaving = true
    this.renderRoleButtons()
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    const type = this.routeType
    const editingId = this.editingRouteId
    const body = {
      [type]: {
        name: this.nameInputTarget.value.trim(),
        grade: this.gradeInputTarget.value,
        ...this.draft
      }
    }

    try {
      const url = editingId ? this.routesUrl(type).replace(/\.json$/, "") + "/" + editingId : this.routesUrl(type)
      const response = await fetch(url, {
        method: editingId ? "PATCH" : "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": token },
        body: JSON.stringify(body)
      })
      const result = await response.json()
      if (!response.ok) throw new Error(result.errors?.join(" ") || "Could not save " + type + ".")

      ++this.loadVersions[type]
      delete this.loadErrors[type]
      if (editingId) {
        this.collections[type] = this.collections[type].map((route) => route.id === editingId ? result : route)
      } else {
        this.collections[type].unshift(result)
      }
      this.discardDraft()
      this.selectedRouteId = result.id
      this.renderSubmitters()
      this.renderList()
      this.renderHolds()
      this.selectionTarget.textContent = (editingId ? "Updated " : "Saved ") + type + ": " + result.name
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
