require "application_system_test_case"

class WallAdminTest < ApplicationSystemTestCase
  setup do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "wall-admin-ui-user", info: { name: "Wall Admin", email: "admin@example.com" }
    )
    user = User.create!(provider: "google_oauth2", uid: "wall-admin-ui-user", name: "Wall Admin", email: "admin@example.com")
    WallAdmin.create!(wall_id: "vw-spray", user: user)
    visit "/auth/google_oauth2/callback"
  end

  teardown do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  test "admin opens wall settings and renames the wall" do
    visit walls_path
    click_button "Edit", exact: true
    assert_selector "#wall-settings-vw-spray.is-open"
    fill_in "Wall name", with: "Updated wall"
    click_button "Save name"

    assert_selector "h2", text: "Updated wall"
    visit wall_path("vw-spray")
    assert_selector "title", text: "Updated wall · Spray", visible: :all
    find(".wall-side-widget summary").click
    find("button[aria-label='Edit wall']").click
    assert_selector "#wall-settings-vw-spray.is-open"
  end

  test "admin edits a hold polygon from wall settings" do
    holds = Wall.find("vw-spray").holds
    original = holds.find { |hold| hold.id == "H0125" }.polygon
    visit wall_path("vw-spray")
    find(".wall-side-widget summary").click
    find("button[aria-label='Edit wall']").click
    click_button "Edit polygons"
    assert_selector ".is-polygon-editing"
    assert_no_selector "#wall-settings-vw-spray.is-open"

    find("[data-hold-key='H0125']").send_keys(:enter)
    assert_selector ".vertex-handle", minimum: 3
    first(".vertex-handle").send_keys(:right)
    moved_by_keyboard = all(".vertex-handle").last["cx"].to_f
    page.driver.browser.action.move_to(all(".vertex-handle").last.native).click_and_hold.move_by(12, 0).release.perform
    assert_operator all(".vertex-handle").last["cx"].to_f, :>, moved_by_keyboard
    radius_at_fit = all(".vertex-handle").last["r"].to_f
    find("[data-wall-zoom-target='zoomIn']").click
    assert_operator all(".vertex-handle").last["r"].to_f, :<, radius_at_fit
    moved_after_zoom = all(".vertex-handle").last["cx"].to_f
    page.driver.browser.action.move_to(all(".vertex-handle").last.native).click_and_hold.move_by(12, 0).release.perform
    assert_operator all(".vertex-handle").last["cx"].to_f, :>, moved_after_zoom
    assert_button "Save polygon", disabled: false
    click_button "Save polygon"

    assert_selector ".polygon-editor-status", text: "Saved H0125."
    assert_selector ".is-polygon-editing"
    saved = Wall.find("vw-spray").holds.find { |hold| hold.id == "H0125" }.polygon
    assert_equal original[0][0] + 1, saved[0][0]
    assert_operator saved.last[0], :>, original.last[0]

    find("[data-hold-key='H0125']").send_keys(:enter)
    first(".vertex-handle").send_keys(:right)
    assert_button "Add polygon", disabled: true
    click_button "Discard changes"
    assert_equal saved, Wall.find("vw-spray").holds.find { |hold| hold.id == "H0125" }.polygon

    find(".wall-stage").send_keys("0")
    click_button "Add polygon"
    assert_no_button "Delete polygon"
    bounds = find(".wall-overlay").evaluate_script("this.getBoundingClientRect().toJSON()")
    actions = page.driver.browser.action
    actions.move_to_location(bounds.fetch("left").round + 50, bounds.fetch("top").round + 50).click
    actions.move_by(30, 0).click
    actions.move_by(0, 30).click.perform
    assert_selector ".new-polygon-dot", count: 3
    click_button "Save polygon"
    assert_selector ".polygon-editor-status", text: /Saved H\d+/
    assert_no_selector ".new-polygon-draft"
    updated_holds = Wall.find("vw-spray").holds
    assert_equal holds.size + 1, updated_holds.size
    new_hold_id = updated_holds.last.id
    find("[data-hold-key='#{new_hold_id}']").send_keys(:enter)
    assert_selector ".vertex-handle", count: 3

    click_button "Done"
    assert_no_selector ".is-polygon-editing"
  end
end
