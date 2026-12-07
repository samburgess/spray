import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_map_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallMap } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

test("clicking the selected route clears its preview", () => {
  const controller = new WallMap()
  controller.routeType = "boulder"
  controller.collections = { boulder: [{ id: 5, name: "Original" }], circuit: [] }
  controller.selectionTarget = {}
  controller.renderHolds = () => {}
  controller.renderList = () => {}
  let closed = false
  controller.closeDrawers = () => { closed = true }
  const event = { currentTarget: { dataset: { routeId: "5" } } }

  controller.previewRoute(event)
  assert.equal(controller.selectedRouteId, 5)
  assert.equal(controller.selectionTarget.textContent, "Selected boulder: Original")
  assert.equal(closed, false)

  controller.previewRoute(event)
  assert.equal(controller.selectedRouteId, null)
  assert.equal(controller.selectionTarget.textContent, "No hold selected.")
  assert.equal(closed, false)
})

test("deleting an edited boulder removes it and returns to the list", async () => {
  const controller = new WallMap()
  const route = { id: 5, name: "Original", editable: true }
  controller.routeType = "boulder"
  controller.collections = { boulder: [route], circuit: [] }
  controller.loadVersions = { boulder: 0, circuit: 0 }
  controller.bouldersUrlValue = "/walls/vw-spray/boulders"
  controller.editingRouteId = 5
  controller.selectionTarget = {}
  controller.formTarget = { setAttribute() {}, removeAttribute() {} }
  controller.clearFormError = () => {}
  controller.renderRoleButtons = () => {}
  controller.renderSubmitters = () => {}
  controller.discardDraft = () => { controller.editingRouteId = null }
  let drawer
  controller.showDrawer = (name) => { drawer = name }
  const previousDocument = globalThis.document
  const previousWindow = globalThis.window
  const previousFetch = globalThis.fetch
  let request
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.window = { confirm: () => true }
  globalThis.fetch = async (url, options) => {
    request = { url, ...options }
    return { ok: true }
  }
  try {
    await controller.deleteRoute()
    assert.equal(request.url, "/walls/vw-spray/boulders/5")
    assert.equal(request.method, "DELETE")
    assert.equal(request.headers["X-CSRF-Token"], "csrf")
    assert.deepEqual(controller.collections.boulder, [])
    assert.equal(controller.editingRouteId, null)
    assert.equal(controller.selectionTarget.textContent, "Deleted boulder: Original")
    assert.equal(drawer, "list")
  } finally {
    globalThis.document = previousDocument
    globalThis.window = previousWindow
    globalThis.fetch = previousFetch
  }
})

test("editing loads existing boulder roles into a separate draft", () => {
  const route = {
    id: 5, editable: true, name: "Original", initial_grade: "V2", feet_mode: "set",
    start_hold_ids: ["H0001"], hand_foot_hold_ids: ["H0002"], finish_hold_ids: ["H0003"], feet_only_hold_ids: []
  }
  const controller = new WallMap()
  controller.routeType = "boulder"
  controller.collections = { boulder: [route], circuit: [] }
  controller.nameInputTarget = { value: "", focus() {} }
  controller.gradeInputTarget = { value: "" }
  controller.clearFormError = () => {}
  controller.renderType = () => {}
  controller.renderRoleButtons = () => {}
  controller.renderHolds = () => {}
  controller.renderList = () => {}
  controller.showDrawer = () => {}

  controller.editRoute({ currentTarget: { dataset: { routeId: "5" } } })
  assert.equal(controller.editingRouteId, 5)
  assert.equal(controller.nameInputTarget.value, "Original")
  assert.equal(controller.gradeInputTarget.value, "V2")
  assert.deepEqual(controller.draft.hand_foot_hold_ids, ["H0002"])
  controller.draft.hand_foot_hold_ids.push("H0004")
  assert.deepEqual(route.hand_foot_hold_ids, ["H0002"])
})

test("saving an edited boulder uses PATCH and replaces its list entry", async () => {
  const controller = new WallMap()
  const original = { id: 5, name: "Original" }
  controller.routeType = "boulder"
  controller.collections = { boulder: [original], circuit: [] }
  controller.loadVersions = { boulder: 0, circuit: 0 }
  controller.loadErrors = {}
  controller.bouldersUrlValue = "/walls/vw-spray/boulders"
  controller.editingRouteId = 5
  controller.draft = { feet_mode: "set", start_hold_ids: ["H0001"], hand_foot_hold_ids: ["H0002"], finish_hold_ids: [], feet_only_hold_ids: [] }
  controller.nameInputTarget = { value: "Revised" }
  controller.gradeInputTarget = { value: "V3" }
  const busyAttributes = new Map()
  controller.formTarget = {
    reportValidity: () => true,
    setAttribute: (name, value) => busyAttributes.set(name, value),
    removeAttribute: (name) => busyAttributes.delete(name)
  }
  const buttonClasses = new Set()
  controller.saveButtonTarget = { classList: { add: (name) => buttonClasses.add(name), remove: (name) => buttonClasses.delete(name) } }
  controller.saveLabelTarget = { textContent: "" }
  controller.selectionTarget = {}
  controller.addToggleTarget = { focus() {} }
  controller.clearFormError = () => {}
  controller.renderRoleButtons = () => {}
  controller.renderType = () => { controller.saveLabelTarget.textContent = controller.editingRouteId ? "Save changes" : "Save boulder" }
  controller.renderSubmitters = () => {}
  controller.renderList = () => {}
  controller.renderHolds = () => {}
  controller.closeDrawers = () => {}
  controller.discardDraft = () => { controller.editingRouteId = null }
  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  let request
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async (url, options) => {
    request = { url, ...options }
    return { ok: true, json: async () => ({ ...original, name: "Revised", editable: true }) }
  }
  try {
    const save = controller.saveRoute({ preventDefault() {} })
    assert.equal(busyAttributes.get("aria-busy"), "true")
    assert.equal(buttonClasses.has("is-saving"), true)
    assert.equal(controller.saveLabelTarget.textContent, "Saving…")
    await save
    assert.equal(request.url, "/walls/vw-spray/boulders/5")
    assert.equal(request.method, "PATCH")
    assert.equal(JSON.parse(request.body).boulder.name, "Revised")
    assert.equal(controller.collections.boulder.length, 1)
    assert.equal(controller.collections.boulder[0].name, "Revised")
    assert.equal(controller.selectionTarget.textContent, "Updated boulder: Revised")
    assert.equal(busyAttributes.has("aria-busy"), false)
    assert.equal(buttonClasses.has("is-saving"), false)
    assert.equal(controller.saveLabelTarget.textContent, "Save boulder")
  } finally {
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})

test("logging an ascent posts optional details and updates the route grade", async () => {
  const controller = new WallMap()
  const route = { id: 5, name: "Original", grade: "V2" }
  controller.routeType = "boulder"
  controller.collections = { boulder: [route], circuit: [] }
  controller.selectionTarget = {}
  let rendered = false
  controller.renderList = () => { rendered = true }
  const submit = { disabled: false }
  const error = { hidden: true, textContent: "" }
  const form = {
    action: "/walls/vw-spray/boulders/5/ascents",
    dataset: { routeId: "5" },
    querySelector: (selector) => selector.includes("submit") ? submit : error,
    elements: { namedItem: (name) => ({ value: name === "notes" ? "Fun" : "V4" }) }
  }
  const previousDocument = globalThis.document
  const previousFetch = globalThis.fetch
  let request
  globalThis.document = { querySelector: () => ({ content: "csrf" }) }
  globalThis.fetch = async (url, options) => {
    request = { url, ...options }
    return { ok: true, json: async () => ({ grade: "V3", ascent_count: 1 }) }
  }
  try {
    await controller.logAscent({ preventDefault() {}, currentTarget: form })
    assert.equal(request.url, form.action)
    assert.equal(request.method, "POST")
    assert.deepEqual(JSON.parse(request.body), { ascent: { notes: "Fun", suggested_grade: "V4" } })
    assert.equal(route.grade, "V3")
    assert.equal(route.ascent_count, 1)
    assert.equal(rendered, true)
    assert.equal(submit.disabled, false)
  } finally {
    globalThis.document = previousDocument
    globalThis.fetch = previousFetch
  }
})
