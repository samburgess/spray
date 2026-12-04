import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/wall_map_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
const { default: WallMap } = await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)

function classes() {
  const values = new Set()
  return { toggle(name, active) { if (active) values.add(name); else values.delete(name) }, contains: (name) => values.has(name) }
}

test("swiping down minimizes the add drawer and swiping up restores the draft", () => {
  const previousWindow = globalThis.window
  const previousDocument = globalThis.document
  globalThis.window = { matchMedia: () => ({ matches: true }) }
  globalThis.document = { activeElement: null }
  try {
    const controller = new WallMap()
    controller.currentDrawer = "add"
    controller.addDrawerTarget = { classList: classes(), contains: () => false }
    controller.element = { classList: classes() }
    controller.formTarget = { inert: false }
    controller.drawerCloseTarget = { inert: false }
    controller.drawerGripTarget = { setAttribute(name, value) { this[name] = value } }
    controller.gripLabelTarget = { textContent: "" }
    const target = { closest: () => null }
    const swipe = (startY, endY) => {
      controller.startDrawerSwipe({ target, touches: [{ clientX: 20, clientY: startY }] })
      controller.endDrawerSwipe({ changedTouches: [{ clientX: 20, clientY: endY }], cancelable: true, preventDefault() {} })
    }

    swipe(100, 185)
    assert.equal(controller.addCollapsed, true)
    assert.equal(controller.addDrawerTarget.classList.contains("is-collapsed"), true)
    assert.equal(controller.element.classList.contains("is-add-collapsed"), true)
    assert.equal(controller.formTarget.inert, true)
    assert.equal(controller.drawerGripTarget["aria-expanded"], "false")

    swipe(185, 100)
    assert.equal(controller.addCollapsed, false)
    assert.equal(controller.formTarget.inert, false)
    assert.equal(controller.drawerGripTarget["aria-expanded"], "true")
  } finally {
    globalThis.window = previousWindow
    globalThis.document = previousDocument
  }
})

test("the routes drawer can collapse and expand without losing its list", () => {
  const previousWindow = globalThis.window
  const previousDocument = globalThis.document
  globalThis.window = { matchMedia: () => ({ matches: true }) }
  globalThis.document = { activeElement: null }
  try {
    const controller = new WallMap()
    controller.currentDrawer = "list"
    controller.listDrawerTarget = { classList: classes(), contains: () => false }
    controller.element = { classList: classes() }
    controller.listScrollTarget = { inert: false }
    controller.listCloseTarget = { inert: false }
    controller.listGripTarget = { setAttribute(name, value) { this[name] = value } }
    controller.listGripLabelTarget = { textContent: "" }
    const target = { closest: () => null }
    const swipe = (startY, endY) => {
      controller.startDrawerSwipe({ target, touches: [{ clientX: 20, clientY: startY }] })
      controller.endDrawerSwipe({ changedTouches: [{ clientX: 20, clientY: endY }], cancelable: true, preventDefault() {} })
    }
    swipe(100, 185)
    assert.equal(controller.listCollapsed, true)
    assert.equal(controller.listDrawerTarget.classList.contains("is-collapsed"), true)
    assert.equal(controller.listScrollTarget.inert, true)
    assert.equal(controller.listGripTarget["aria-expanded"], "false")
    swipe(185, 100)
    assert.equal(controller.listCollapsed, false)
    assert.equal(controller.listScrollTarget.inert, false)
    assert.equal(controller.listGripTarget["aria-expanded"], "true")
  } finally {
    globalThis.window = previousWindow
    globalThis.document = previousDocument
  }
})
