import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/mobile_keyboard_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
const MobileKeyboard = (await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)).default

test("keyboard resize preserves the wall height and measures covered space", () => {
  const previousWindow = globalThis.window
  const previousDocument = globalThis.document
  const styles = new Map()
  globalThis.window = {
    innerWidth: 390,
    innerHeight: 800,
    visualViewport: { height: 800, offsetTop: 0 },
    matchMedia: () => ({ matches: true })
  }
  globalThis.document = {
    activeElement: { matches: () => true },
    documentElement: { style: { setProperty: (name, value) => styles.set(name, value) } }
  }
  try {
    const controller = new MobileKeyboard()
    controller.screenWidth = window.innerWidth
    controller.layoutHeight = window.innerHeight
    controller.wallHeight = window.visualViewport.height
    controller.setWallHeight()

    window.innerHeight = 450
    window.visualViewport.height = 430
    window.visualViewport.offsetTop = 20
    controller.updateInset()
    assert.equal(styles.get("--mobile-keyboard-inset"), "350px")
    assert.equal(styles.get("--wall-viewport-height"), "800px")
    assert.ok(controller.focusScrollTimer)

    document.activeElement = { matches: () => false }
    controller.updateInset()
    assert.equal(styles.get("--mobile-keyboard-inset"), "0px")

    document.activeElement = { matches: () => true }
    window.matchMedia = () => ({ matches: false })
    controller.updateInset()
    assert.equal(styles.get("--mobile-keyboard-inset"), "0px")
  } finally {
    globalThis.window = previousWindow
    globalThis.document = previousDocument
  }
})

test("focused drawer field scrolls just above the keyboard", () => {
  const controller = new MobileKeyboard()
  const scrollArea = { scrollTop: 0 }
  const field = {
    closest: () => scrollArea,
    getBoundingClientRect: () => ({ top: 590, bottom: 630 })
  }
  controller.scrollFocusedFieldIntoView(field, { offsetTop: 20, height: 430 })
  assert.equal(scrollArea.scrollTop, 192)

  field.getBoundingClientRect = () => ({ top: 0, bottom: 40 })
  controller.scrollFocusedFieldIntoView(field, { offsetTop: 20, height: 430 })
  assert.equal(scrollArea.scrollTop, 160)
})
