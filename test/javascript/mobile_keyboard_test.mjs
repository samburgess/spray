import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

const source = (await readFile(new URL("../../app/javascript/controllers/mobile_keyboard_controller.js", import.meta.url), "utf8"))
  .replace('import { Controller } from "@hotwired/stimulus"', "class Controller {}")
const MobileKeyboard = (await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)).default

test("mobile drawer tracks the visible viewport while a text field is focused", () => {
  const previousWindow = globalThis.window
  const previousDocument = globalThis.document
  let inset
  globalThis.window = {
    innerHeight: 800,
    visualViewport: { height: 450, offsetTop: 20 },
    matchMedia: () => ({ matches: true })
  }
  globalThis.document = {
    activeElement: { matches: () => true },
    documentElement: { style: { setProperty: (_, value) => { inset = value } } }
  }
  try {
    const controller = new MobileKeyboard()
    controller.updateInset()
    assert.equal(inset, "330px")

    document.activeElement = { matches: () => false }
    controller.updateInset()
    assert.equal(inset, "0px")

    document.activeElement = { matches: () => true }
    window.matchMedia = () => ({ matches: false })
    controller.updateInset()
    assert.equal(inset, "0px")
  } finally {
    globalThis.window = previousWindow
    globalThis.document = previousDocument
  }
})
