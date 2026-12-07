import { readFile } from "node:fs/promises"
import assert from "node:assert/strict"
import test from "node:test"

async function controller(path) {
  const source = (await readFile(new URL(path, import.meta.url), "utf8"))
    .replace('import { Controller } from "@hotwired/stimulus"', 'class Controller {}')
  return (await import(`data:text/javascript;base64,${Buffer.from(source).toString("base64")}`)).default
}

const WallMap = await controller("../../app/javascript/controllers/wall_map_controller.js")
const WallSettings = await controller("../../app/javascript/controllers/wall_settings_controller.js")

test("mobile drawer actions never move focus automatically", () => {
  const previousWindow = globalThis.window
  globalThis.window = { matchMedia: () => ({ matches: true }) }
  try {
    let focusCount = 0
    const map = new WallMap()
    map.isSaving = false
    map.discardDraft = () => {}
    map.closeDrawers = () => {}
    map.addToggleTarget = { focus: () => focusCount++ }
    map.cancelDraft()

    const settings = new WallSettings()
    settings.element = { classList: { contains: () => false } }
    let expanded = "false"
    settings.dispatch = () => {}
    settings.drawerTarget = {
      classList: { add() {}, remove() {} },
      setAttribute() {},
      querySelector: () => ({ focus: () => focusCount++ })
    }
    settings.toggleTarget = {
      getAttribute: () => expanded,
      setAttribute: (_, value) => { expanded = value },
      focus: () => focusCount++
    }
    settings.backdropTarget = {}
    settings.open()
    settings.close()
    assert.equal(focusCount, 0)
  } finally {
    globalThis.window = previousWindow
  }
})
