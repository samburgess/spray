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
    "list", "listCount", "filters", "filtersToggle", "nameFilter", "gradeFilter", "submitterFilter", "sort",
    "form", "nameInput", "gradeInput", "formError", "saveButton", "saveLabel", "deleteButton",
    "roleButton", "startCount", "finishCount", "feetCount",
    "typeButton", "composeTypeButton", "listTitle", "feetModeInput",
    "nameLabel", "gradeLabel", "drawerGrip", "drawerClose",
    "listGrip", "listClose", "listScroll"
  ]

  static values = { bouldersUrl: String, circuitsUrl: String, boulderGrades: Array, circuitGrades: Array }

  connect() {
    this.routeType = "boulder"
    this.collections = { boulder: [], circuit: [] }
    this.loadErrors = {}
    this.loadVersions = { boulder: 0, circuit: 0 }
    this.currentDrawer = null
    this.addCollapsed = false
    this.listCollapsed = false
    this.drawerSwipeStart = null
    this.isComposing = false
    this.isSaving = false
    this.editingRouteId = null
    this.activeRole = null
    this.selectedRouteId = null
    this.selectedHoldId = null
    this.draft = this.emptyDraft()
    this.onKeydown = (event) => { if (event.key === "Escape") this.closeDrawers() }
    this.onResize = () => {
      if (!this.isMobileDrawer()) {
        if (this.addCollapsed) this.setAddCollapsed(false)
        if (this.listCollapsed) this.setListCollapsed(false)
      }
      this.backdropTarget.hidden = this.currentDrawer !== "list" || this.isMobileDrawer()
    }
    document.addEventListener("keydown", this.onKeydown)
    window.addEventListener("resize", this.onResize)
    this.renderRoleButtons()
    this.renderType()
    this.loadRoutes()
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
    window.removeEventListener("resize", this.onResize)
  }

  toggleOutlines() {
    const visible = this.element.classList.toggle("outlines-hidden") === false
    this.outlinesToggleTargets.forEach((button) => {
      button.setAttribute("aria-pressed", String(visible))
      button.textContent = visible ? "Hide outlines" : "Show outlines"
    })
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
    const action = this.editingRouteId ? "Edit " : "Add "
    this.addDrawerTarget.setAttribute("aria-label", action + this.routeType)
    this.saveLabelTarget.textContent = this.editingRouteId ? "Save changes" : "Save " + this.routeType
    this.deleteButtonTarget.hidden = !this.editingRouteId
    this.nameLabelTarget.textContent = this.routeType[0].toUpperCase() + this.routeType.slice(1) + " name"
    this.gradeLabelTarget.textContent = this.routeType[0].toUpperCase() + this.routeType.slice(1) + " grade"
    const selectedGrade = this.gradeInputTarget.value
    this.gradeInputTarget.replaceChildren(new Option("", ""), ...this.grades.map((grade) => new Option(grade, grade)))
    this.gradeInputTarget.value = this.grades.includes(selectedGrade) ? selectedGrade : ""
    const selectedFilter = this.gradeFilterTarget.value
    this.gradeFilterTarget.replaceChildren(new Option("", ""), ...this.grades.map((grade) => new Option(grade, grade)))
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
    if (this.element.classList.contains("is-polygon-editing")) return
    if (this.isSaving) return
    if (this.currentDrawer === "list") {
      if (this.listCollapsed) this.setListCollapsed(false)
      else this.closeDrawers()
      return
    }
    if (this.isComposing) this.discardDraft()
    this.showDrawer("list")
    if (!this.isMobileDrawer()) this.filtersToggleTarget.focus()
    this.loadRoutes()
  }

  openAdd() {
    if (this.element.classList.contains("is-polygon-editing")) return
    if (this.isSaving) return
    if (this.currentDrawer === "add") {
      if (this.addCollapsed) this.setAddCollapsed(false)
      else this.closeDrawers()
      return
    }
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
    if (!this.isMobileDrawer()) this.nameInputTarget.focus()
  }

  closeDrawers() {
    this.showDrawer(null)
  }

  showDrawer(name) {
    if (name === "add") this.setAddCollapsed(false)
    if (name === "list") {
      this.filtersTarget.open = false
      this.setListCollapsed(false)
    }
    this.currentDrawer = name
    if (name) this.dispatch("drawer-open")
    const listOpen = name === "list"
    const addOpen = name === "add"
    this.listDrawerTarget.classList.toggle("is-open", listOpen)
    this.addDrawerTarget.classList.toggle("is-open", addOpen)
    this.element.classList.toggle("is-list-open", listOpen)
    this.listDrawerTarget.inert = !listOpen
    this.addDrawerTarget.inert = !addOpen
    this.listDrawerTarget.setAttribute("aria-hidden", String(!listOpen))
    this.addDrawerTarget.setAttribute("aria-hidden", String(!addOpen))
    this.listToggleTarget.setAttribute("aria-expanded", String(listOpen))
    this.addToggleTarget.setAttribute("aria-expanded", String(addOpen))
    this.backdropTarget.hidden = !listOpen || this.isMobileDrawer()
  }

  isMobileDrawer() {
    return typeof window !== "undefined" && window.matchMedia("(max-width: 640px)").matches
  }

  toggleAddCollapse() {
    if (this.currentDrawer !== "add" || !this.isMobileDrawer()) return
    this.setAddCollapsed(!this.addCollapsed)
  }

  setAddCollapsed(collapsed) {
    this.addCollapsed = collapsed
    this.addDrawerTarget.classList.toggle("is-collapsed", collapsed)
    this.element.classList.toggle("is-add-collapsed", collapsed)
    this.formTarget.inert = collapsed
    this.drawerCloseTarget.inert = collapsed
    this.drawerGripTarget.setAttribute("aria-expanded", String(!collapsed))
    this.drawerGripTarget.setAttribute("aria-label", collapsed ? "Expand add route drawer" : "Collapse add route drawer")
    if (collapsed && this.addDrawerTarget.contains(document.activeElement)) document.activeElement.blur()
  }

  toggleListCollapse() {
    if (this.currentDrawer !== "list" || !this.isMobileDrawer()) return
    this.setListCollapsed(!this.listCollapsed)
  }

  setListCollapsed(collapsed) {
    this.listCollapsed = collapsed
    this.listDrawerTarget.classList.toggle("is-collapsed", collapsed)
    this.element.classList.toggle("is-list-collapsed", collapsed)
    this.listScrollTarget.inert = collapsed
    this.listCloseTarget.inert = collapsed
    this.listGripTarget.setAttribute("aria-expanded", String(!collapsed))
    this.listGripTarget.setAttribute("aria-label", collapsed ? "Expand routes drawer" : "Collapse routes drawer")
    if (collapsed && this.listDrawerTarget.contains(document.activeElement)) document.activeElement.blur()
  }

  startDrawerSwipe(event) {
    if (!this.currentDrawer || !this.isMobileDrawer() || event.touches.length !== 1) return
    const target = event.target
    if (target.closest("button, input, select, textarea, a, summary") && !target.closest(".drawer-grip")) return
    const scrollArea = target.closest(".drawer-form, .drawer-list-scroll")
    if (scrollArea && scrollArea.scrollTop > 0) return
    this.drawerSwipeStart = { x: event.touches[0].clientX, y: event.touches[0].clientY }
  }

  endDrawerSwipe(event) {
    if (!this.drawerSwipeStart || event.changedTouches.length !== 1) return
    const dx = event.changedTouches[0].clientX - this.drawerSwipeStart.x
    const dy = event.changedTouches[0].clientY - this.drawerSwipeStart.y
    this.drawerSwipeStart = null
    if (Math.abs(dy) < 70 || Math.abs(dy) <= Math.abs(dx)) return
    const collapsed = dy > 0
    if (this.currentDrawer === "add") {
      if (collapsed === this.addCollapsed) return
      this.setAddCollapsed(collapsed)
    } else if (this.currentDrawer === "list") {
      if (collapsed === this.listCollapsed) return
      this.setListCollapsed(collapsed)
    } else return
    if (event.cancelable) event.preventDefault()
  }

  cancelDrawerSwipe() {
    this.drawerSwipeStart = null
  }

  cancelDraft() {
    if (this.isSaving) return
    this.discardDraft()
    this.closeDrawers()
    if (!this.isMobileDrawer()) this.addToggleTarget.focus()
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
    if (this.element.classList.contains("is-polygon-editing")) return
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

  preparePolygonEditing() {
    if (this.isComposing) this.discardDraft()
    this.closeDrawers()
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
    this.startCountTarget.textContent = this.draft.start_hold_ids.length
    this.finishCountTarget.textContent = this.draft.finish_hold_ids.length
    this.feetCountTarget.textContent = this.draft.feet_only_hold_ids.length
    this.saveButtonTarget.disabled = this.draft.start_hold_ids.length === 0 || this.isSaving
    this.deleteButtonTarget.disabled = this.isSaving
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
    button.dataset.routeId = route.id
    button.setAttribute("aria-pressed", String(route.id === this.selectedRouteId))

    const heading = document.createElement("span")
    heading.className = "route-card-heading"
    const name = document.createElement("strong")
    name.textContent = route.name
    name.title = route.name
    const grade = document.createElement("span")
    grade.className = "route-grade"
    grade.textContent = route.grade
    heading.append(name, grade)

    const detail = document.createElement("span")
    detail.className = "route-card-detail"
    detail.textContent = route.submitter + " · " + new Date(route.created_at).toLocaleDateString()

    const holds = document.createElement("span")
    holds.className = "route-card-holds"
    const holdCount = route.start_hold_ids.length + (route.hand_foot_hold_ids || []).length + route.finish_hold_ids.length
    holds.textContent = holdCount + " " + (holdCount === 1 ? "hold" : "holds")

    button.append(heading, detail, holds)

    const entry = document.createElement("div")
    entry.className = "route-card-entry"
    const row = document.createElement("div")
    row.className = "route-card-row"
    row.classList.toggle("is-selected", route.id === this.selectedRouteId)
    row.dataset.action = "click->wall-map#previewRoute"
    row.dataset.routeId = route.id
    const actions = document.createElement("div")
    actions.className = "route-card-actions"
    const info = document.createElement("a")
    info.href = route.detail_url
    info.className = "route-icon-button"
    info.textContent = "i"
    info.setAttribute("aria-label", "Ascent info for " + route.name)
    info.title = "Ascent info"
    info.addEventListener("click", (event) => event.stopPropagation())
    const tick = route.can_log_ascent ? document.createElement("button") : document.createElement("a")
    if (route.can_log_ascent) {
      tick.type = "button"
      tick.dataset.action = "wall-map#toggleAscent"
      tick.setAttribute("aria-expanded", "false")
      tick.setAttribute("aria-controls", "ascent-form-" + this.routeType + "-" + route.id)
    } else {
      tick.href = route.login_url
      tick.addEventListener("click", (event) => event.stopPropagation())
    }
    tick.className = "route-icon-button"
    tick.textContent = "✓"
    tick.setAttribute("aria-label", (route.can_log_ascent ? "Log ascent of " : "Sign in to log ascent of ") + route.name)
    tick.title = "Log ascent"
    actions.append(info, tick)
    if (route.editable) {
      const edit = document.createElement("button")
      edit.type = "button"
      edit.className = "route-edit-button"
      edit.textContent = "Edit"
      edit.setAttribute("aria-label", "Edit " + route.name)
      edit.dataset.action = "wall-map#editRoute"
      edit.dataset.routeId = route.id
      actions.append(edit)
    }
    row.append(button, actions)
    entry.append(row)
    if (route.can_log_ascent) entry.append(this.ascentForm(route))
    return entry
  }

  ascentForm(route) {
    const form = document.createElement("form")
    form.className = "route-ascent-form"
    form.id = "ascent-form-" + this.routeType + "-" + route.id
    form.action = route.ascents_url
    form.dataset.routeId = route.id
    form.dataset.action = "submit->wall-map#logAscent"
    form.hidden = true

    const notesLabel = document.createElement("label")
    notesLabel.textContent = "Notes (optional)"
    const notes = document.createElement("textarea")
    notes.name = "notes"
    notes.rows = 3
    notes.maxLength = 2000
    notesLabel.append(notes)

    const gradeLabel = document.createElement("label")
    gradeLabel.textContent = "Suggested grade (optional)"
    const grade = document.createElement("select")
    grade.name = "suggested_grade"
    grade.replaceChildren(new Option("No suggestion", ""), ...this.grades.map((value) => new Option(value, value)))
    gradeLabel.append(grade)

    const error = document.createElement("p")
    error.className = "route-ascent-error"
    error.setAttribute("role", "alert")
    error.hidden = true
    const submit = document.createElement("button")
    submit.type = "submit"
    submit.textContent = "Log ascent"
    form.append(notesLabel, gradeLabel, error, submit)
    return form
  }

  toggleAscent(event) {
    event.stopPropagation()
    const tick = event.currentTarget
    const form = tick.closest(".route-card-entry").querySelector(".route-ascent-form")
    form.hidden = !form.hidden
    tick.setAttribute("aria-expanded", String(!form.hidden))
    if (!form.hidden && !this.isMobileDrawer()) form.querySelector("textarea").focus()
  }

  async logAscent(event) {
    event.preventDefault()
    const form = event.currentTarget
    const submit = form.querySelector('button[type="submit"]')
    const error = form.querySelector(".route-ascent-error")
    if (submit.disabled) return
    submit.disabled = true
    error.hidden = true
    const routeId = Number(form.dataset.routeId)
    const route = this.routes.find((item) => item.id === routeId)
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    try {
      const response = await fetch(form.action, {
        method: "POST",
        headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": token },
        body: JSON.stringify({ ascent: {
          notes: form.elements.namedItem("notes").value,
          suggested_grade: form.elements.namedItem("suggested_grade").value
        } })
      })
      const result = await response.json()
      if (!response.ok) throw new Error(result.errors?.join(" ") || "Could not log ascent.")
      route.grade = result.grade
      route.ascent_count = result.ascent_count
      this.renderList()
      this.selectionTarget.textContent = "Ascent logged: " + route.name
    } catch (failure) {
      error.textContent = failure.message
      error.hidden = false
    } finally {
      submit.disabled = false
    }
  }

  editRoute(event) {
    event.stopPropagation?.()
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
    this.gradeInputTarget.value = route.initial_grade
    this.clearFormError()
    this.renderType()
    this.renderRoleButtons()
    this.renderHolds()
    this.renderList()
    this.showDrawer("add")
    if (!this.isMobileDrawer()) this.nameInputTarget.focus()
  }

  previewRoute(event) {
    const routeId = Number(event.currentTarget.dataset.routeId)
    this.selectedRouteId = this.selectedRouteId === routeId ? null : routeId
    this.selectedHoldId = null
    const selected = this.routes.find((route) => route.id === this.selectedRouteId)
    this.selectionTarget.textContent = selected ? "Selected " + this.routeType + ": " + selected.name : "No hold selected."
    this.renderHolds()
    this.renderList()
  }

  async deleteRoute() {
    if (this.isSaving || !this.editingRouteId) return
    const type = this.routeType
    const route = this.routes.find((item) => item.id === this.editingRouteId)
    if (!route?.editable || !window.confirm("Delete " + route.name + "? This cannot be undone.")) return

    this.isSaving = true
    this.formTarget.setAttribute("aria-busy", "true")
    this.clearFormError()
    this.renderRoleButtons()
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    try {
      const url = this.routesUrl(type).replace(/\.json$/, "") + "/" + route.id
      const response = await fetch(url, { method: "DELETE", headers: { Accept: "application/json", "X-CSRF-Token": token } })
      if (!response.ok) {
        const result = await response.json()
        throw new Error(result.errors?.join(" ") || "Could not delete " + type + ".")
      }
      ++this.loadVersions[type]
      this.collections[type] = this.collections[type].filter((item) => item.id !== route.id)
      this.discardDraft()
      this.renderSubmitters()
      this.selectionTarget.textContent = "Deleted " + type + ": " + route.name
      this.showDrawer("list")
    } catch (error) {
      this.showFormError(error.message)
    } finally {
      this.isSaving = false
      this.formTarget.removeAttribute("aria-busy")
      this.renderRoleButtons()
    }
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
    this.formTarget.setAttribute("aria-busy", "true")
    this.saveButtonTarget.classList.add("is-saving")
    this.saveLabelTarget.textContent = "Saving…"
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
      if (!this.isMobileDrawer()) this.addToggleTarget.focus()
    } catch (error) {
      this.showFormError(error.message)
    } finally {
      this.isSaving = false
      this.formTarget.removeAttribute("aria-busy")
      this.saveButtonTarget.classList.remove("is-saving")
      this.renderType()
      this.renderRoleButtons()
    }
  }
}
