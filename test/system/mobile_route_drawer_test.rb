require "application_system_test_case"

class MobileRouteDrawerTest < ApplicationSystemTestCase
  setup do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "mobile-drawer-user", info: { name: "Mobile Setter", email: "mobile@example.com" }
    )
    page.driver.browser.manage.window.resize_to(390, 844)
    visit "/auth/google_oauth2/callback"
    visit wall_path("vw-spray")
  end

  teardown do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  test "route type scrolls with the form and the add drawer can be tucked away" do
    assert_equal "0px", page.evaluate_script('getComputedStyle(document.querySelector(".wall-page-main")).paddingLeft')
    assert_in_delta page.evaluate_script("window.innerWidth"), page.evaluate_script('document.querySelector(".wall-stage").getBoundingClientRect().width'), 1
    find("[data-wall-map-target='addToggle']").click
    within "#add-route-form" do
      assert_selector ".drawer-compose-tabs"
      assert_no_text "Submitter"
    end
    assert_equal "", page.evaluate_script('document.querySelector("[data-wall-map-target=gradeInput]").selectedOptions[0].textContent')
    click_button "Circuit", exact: true
    assert_equal "", page.evaluate_script('document.querySelector("[data-wall-map-target=gradeInput]").selectedOptions[0].textContent')
    click_button "Boulder", exact: true
    assert_equal "auto", page.evaluate_script('getComputedStyle(document.querySelector("#add-route-form")).overflowY')
    assert page.evaluate_script('document.querySelector(".drawer-compose-header").getBoundingClientRect().height <= 46')
    assert_selector ".drawer-compose-intro .drawer-close"
    assert page.evaluate_script('document.querySelector("#add-route-form").scrollHeight > document.querySelector("#add-route-form").clientHeight')
    assert page.evaluate_script('document.querySelector("#add-route-form").scrollTop = 100; document.querySelector("#add-route-form").scrollTop > 0')

    find(".drawer-compose-top .drawer-grip").click
    assert_selector "#add-boulder-drawer.is-collapsed"
    assert_selector "#add-route-form[inert]", visible: :all
    assert_selector ".wall-canvas.is-add-collapsed"
    sleep 0.3 # Wait for the drawer's slide transition before checking its visible handle.
    assert_in_delta 44, page.evaluate_script('window.innerHeight - document.querySelector("#add-boulder-drawer").getBoundingClientRect().top'), 1
    assert_controls_above_drawer("#add-boulder-drawer")

    find(".drawer-compose-top .drawer-grip").click
    assert_no_selector "#add-boulder-drawer.is-collapsed"
    assert_selector "#add-route-form:not([inert])"
  end

  test "routes drawer scrolls as one sheet and shares its handle row with close" do
    5.times do |i|
      Boulder.create!(wall_id: "vw-spray", name: "Route #{i}", grade: "V1", submitter: "Setter", start_hold_ids: %w[H0001])
    end
    find("[data-wall-map-target='listToggle']").click
    assert_selector "#boulders-drawer.is-open"
    assert_selector ".route-filters:not([open]) summary", text: "5 boulders"
    assert_no_field "Name"
    find(".route-filters summary").click
    assert_field "Name"
    assert_field "Sort"
    assert_equal "auto", page.evaluate_script('getComputedStyle(document.querySelector("#route-list-scroll")).overflowY')
    assert_equal "", page.evaluate_script('document.querySelector("[data-wall-map-target=gradeFilter]").selectedOptions[0].textContent')
    assert page.evaluate_script('document.querySelector(".drawer-list-header").getBoundingClientRect().height <= 46')
    assert_selector ".route-type-picker .drawer-close"
    assert page.evaluate_script('document.querySelector("#route-list-scroll").scrollHeight > document.querySelector("#route-list-scroll").clientHeight')

    find(".drawer-list-header .drawer-grip").click
    assert_selector "#boulders-drawer.is-collapsed"
    assert_selector "#route-list-scroll[inert]", visible: :all
    sleep 0.3
    assert_in_delta 44, page.evaluate_script('window.innerHeight - document.querySelector("#boulders-drawer").getBoundingClientRect().top'), 1
    assert_controls_above_drawer("#boulders-drawer")

    find(".drawer-list-header .drawer-grip").click
    assert_no_selector "#boulders-drawer.is-collapsed"
    assert_selector "#route-list-scroll:not([inert])"
  end

  test "wall tools hide zoom buttons while pinch zoom fills a portrait viewport" do
    initial_stage = page.evaluate_script('document.querySelector(".wall-stage").getBoundingClientRect().toJSON()')
    assert_selector ".wall-side-widget:not([open])"
    find(".wall-side-widget summary").click
    within ".wall-side-widget" do
      assert_no_selector ".wall-zoom-controls", visible: true
      assert_selector "button[data-action='wall-map#toggleOutlines'][aria-pressed='false']", text: "Show outlines"
      assert_no_selector "button[aria-label='Fit']"
    end
    page.execute_script("window.Stimulus.getControllerForElementAndIdentifier(document.querySelector('.wall-canvas'), 'wall-zoom').zoomAt(3)")
    zoomed_stage = page.evaluate_script('document.querySelector(".wall-stage").getBoundingClientRect().toJSON()')
    assert_in_delta initial_stage["top"], zoomed_stage["top"], 1
    assert_operator zoomed_stage["height"], :>, initial_stage["height"]
    assert_operator zoomed_stage["height"], :>, zoomed_stage["width"]
    assert_operator zoomed_stage["bottom"], :<=, page.evaluate_script("window.innerHeight")
  end

  test "route shows grade by name, hold count, and inline ascent form" do
    setter = User.find_by!(uid: "mobile-drawer-user")
    Boulder.create!(wall_id: "vw-spray", user: setter, name: "My route", grade: "V3", submitter: setter.name,
      start_hold_ids: %w[H0001], hand_foot_hold_ids: %w[H0002], finish_hold_ids: %w[H0003], feet_only_hold_ids: %w[H0004])
    visit wall_path("vw-spray")
    find("[data-wall-map-target='listToggle']").click
    row = find(".route-card-row", text: "My route")
    assert_selector ".route-card-heading .route-grade", text: "V3"
    assert_selector ".route-card-holds", text: "3 holds"
    assert_no_text "feet only"
    assert_operator page.evaluate_script('document.querySelector(".route-card-heading .route-grade").getBoundingClientRect().left'), :>, page.evaluate_script('document.querySelector(".route-card-heading strong").getBoundingClientRect().right')
    assert_equal "pointer", page.evaluate_script('getComputedStyle(document.querySelector(".route-card-row")).cursor')

    row.find("button[aria-label='Log ascent of My route']").click
    assert_selector ".route-ascent-form:not([hidden])"
    within ".route-ascent-form:not([hidden])" do
      fill_in "Notes (optional)", with: "Nice moves"
      select "V5", from: "Suggested grade (optional)"
      click_button "Log ascent"
    end
    assert_selector ".route-card-heading .route-grade", text: "V4"

    row = find(".route-card-row", text: "My route")
    row.find(".route-card-heading .route-grade").click
    assert_selector "[data-wall-map-target='selection']", text: "Selected boulder: My route", visible: :all
    assert_selector "#boulders-drawer.is-open"
    assert_selector ".route-card-row.is-selected", text: "My route"
    row = find(".route-card-row", text: "My route")
    assert_equal "rgb(41, 41, 47)", page.evaluate_script('getComputedStyle(document.querySelector(".route-card-row.is-selected")).backgroundColor')
    row.find("a[aria-label='Ascent info for My route']").click
    assert_selector "h2", text: "Ascents"
    assert_text "Nice moves"
    assert_no_selector "main form"
  end

  private

  def assert_controls_above_drawer(selector)
    drawer_top = find(selector).evaluate_script("this.getBoundingClientRect().top")
    all(".drawer-trigger", count: 2).each do |button|
      assert_in_delta 16, drawer_top - button.evaluate_script("this.getBoundingClientRect().bottom"), 1
    end
  end
end
