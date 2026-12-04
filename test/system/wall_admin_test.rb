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
end
