require "application_system_test_case"

class CircuitsTest < ApplicationSystemTestCase
  setup do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "circuit-ui-user", info: { name: "Circuit Setter", email: "setter@example.com" }
    )
    visit "/auth/google_oauth2/callback"
    visit wall_path("vw-spray")
  end

  teardown do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  test "creates open and set feet circuits and browses separate lists" do
    Boulder.create!(wall_id: "vw-spray", name: "Existing boulder", grade: "V1", submitter: "Setter", start_hold_ids: %w[H0004])
    find("[data-wall-map-target='addToggle']").click
    assert_field "Boulder name"
    assert_field "Boulder grade"
    assert_selector "button[data-role='start'][aria-pressed='false']"
    click_button "Circuit", exact: true
    assert_selector "[data-wall-map-target='composeTypeButton'][data-route-type='circuit'][aria-pressed='true']"
    assert_field "Circuit name"
    assert_field "Circuit grade"
    assert_no_selector "select[data-wall-map-target='gradeInput'] option[value='V3']"
    assert_selector "select[data-wall-map-target='gradeInput'] option[value='5.15d']"
    fill_in "Circuit name", with: "Open circuit"
    select "5.10a", from: "Circuit grade"
    click_button "Start"
    find("[data-hold-key='H0001']").send_keys(:enter)
    click_button "Start"
    assert_selector "button[data-role='start'][aria-pressed='false']"
    find("[data-hold-key='H0005']").send_keys(:enter)
    assert_selector "[data-hold-key='H0005'].is-hand-foot"
    find("[data-hold-key='H0005']").send_keys(:enter)
    assert_no_selector "[data-hold-key='H0005'].is-hand-foot"
    click_button "Feet only"
    find("[data-hold-key='H0002']").send_keys(:enter)
    assert_selector "[data-hold-key='H0002'].is-feet"
    select "Open feet", from: "Feet"
    assert_selector "button[data-role='feet'][disabled]"
    assert_no_selector "[data-hold-key='H0002'].is-feet"
    assert_selector "[data-wall-map-target='feetCount']", text: "0"
    click_button "Save circuit"
    assert_selector "[data-wall-map-target='selection']", text: "Saved circuit: Open circuit", visible: :all
    assert_equal "open", Circuit.find_by!(name: "Open circuit").feet_mode
    assert_empty Circuit.find_by!(name: "Open circuit").feet_only_hold_ids

    find("[data-wall-map-target='addToggle']").click
    fill_in "Circuit name", with: "Set circuit"
    select "5.9", from: "Circuit grade"
    assert_selector "button[data-role='feet']:not([disabled])"
    click_button "Start"
    find("[data-hold-key='H0002']").send_keys(:enter)
    click_button "Start"
    find("[data-hold-key='H0005']").send_keys(:enter)
    click_button "Feet only"
    find("[data-hold-key='H0003']").send_keys(:enter)
    click_button "Save circuit"
    assert_selector "[data-wall-map-target='selection']", text: "Saved circuit: Set circuit", visible: :all
    assert_equal %w[H0003], Circuit.find_by!(name: "Set circuit").feet_only_hold_ids
    assert_equal %w[H0005], Circuit.find_by!(name: "Set circuit").hand_foot_hold_ids

    visit wall_path("vw-spray")
    find("[data-wall-map-target='listToggle']").click
    assert_text "Existing boulder"
    assert_selector ".route-filters summary:focus"
    assert_no_text "Open circuit"
    click_button "Circuits", exact: true
    assert_selector ".route-filters:not([open]) summary", text: "Sort & filter"
    assert_no_field "Sort"
    find(".route-filters summary").click
    assert_selector "select[data-wall-map-target='gradeFilter'] option[value='5.15d']"
    assert_no_selector "select[data-wall-map-target='gradeFilter'] option[value='V3']"
    assert_text "Open circuit"
    assert_text "Set circuit"
    assert_no_text "Existing boulder"
    select "Grade: easy to hard", from: "Sort"
    assert_match(/Set circuit.*Open circuit/m, find("[data-wall-map-target='list']").text)
    fill_in "Name", with: "Open"
    assert_no_text "Set circuit"
    find(".route-card", text: "Open circuit").click
    assert_selector "[data-hold-key='H0001'].is-start"
    assert_no_selector ".hold-group.is-feet"
    click_button "Close routes"
    find("[data-wall-map-target='listToggle']").click
    assert_selector ".route-filters:not([open]) summary", text: "1 circuit of 2"
    assert_no_text "Set circuit"
    assert_selector ".route-card[aria-pressed='true']", text: "Open circuit"
    find(".route-card", text: "Open circuit").click
    assert_no_selector "[data-hold-key='H0001'].is-start"
    assert_selector "[data-wall-map-target='selection']", text: "No hold selected.", visible: :all
    assert_selector ".route-card[aria-pressed='false']", text: "Open circuit"
  end
end
