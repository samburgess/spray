require "test_helper"

class WallAdminsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @previous_site_admin_email = ENV["SITE_ADMIN_EMAIL"]
    ENV["SITE_ADMIN_EMAIL"] = "admin@example.com"
  end

  teardown do
    ENV["SITE_ADMIN_EMAIL"] = @previous_site_admin_email
  end

  test "site admin can assign and remove an existing user" do
    sign_in_as_google(uid: "wall-user", email: "wall@example.com", name: "Wall User")
    delete logout_url
    sign_in_as_google(uid: "site-admin", email: "admin@example.com", name: "Sam")

    get walls_url
    assert_select "a[aria-label='Your profile'][href=?]", user_path(User.find_by!(uid: "site-admin"))
    assert_select "form[action=?]", wall_wall_admins_path("vw-spray")
    assert_select "button[data-action='wall-settings#open']", text: "Edit"

    post wall_wall_admins_url("vw-spray"), params: { email: " WALL@example.com ", return_to: "index" }
    assert_redirected_to walls_path
    assignment = WallAdmin.find_by!(wall_id: "vw-spray", user: User.find_by!(uid: "wall-user"))

    get wall_url("vw-spray")
    assert_select "p", text: "wall@example.com"

    delete wall_wall_admin_url("vw-spray", assignment), params: { return_to: "index" }
    assert_redirected_to walls_path
    assert_not WallAdmin.exists?(id: assignment.id)
  end

  test "wall admins cannot assign other wall admins" do
    sign_in_as_google(uid: "wall-user", email: "wall@example.com")
    user = User.find_by!(uid: "wall-user")
    WallAdmin.create!(wall_id: "vw-spray", user: user)

    get wall_url("vw-spray")
    assert_select "form[action=?]", wall_wall_admins_path("vw-spray"), count: 0

    post wall_wall_admins_url("vw-spray"), params: { email: "someone@example.com" }
    assert_response :forbidden
    delete wall_wall_admin_url("vw-spray", WallAdmin.find_by!(user: user)), params: {}
    assert_response :forbidden
  end

  test "guests cannot assign wall admins" do
    post wall_wall_admins_url("vw-spray"), params: { email: "someone@example.com" }
    assert_response :forbidden
  end

  test "site admin can edit any wall without a wall assignment" do
    sign_in_as_google(uid: "site-admin", email: "admin@example.com", name: "Sam")

    assert User.find_by!(uid: "site-admin").admin?
    assert_equal 0, WallAdmin.count
    get map_wall_url("vw-spray")
    assert_response :success
    patch wall_url("vw-spray"), params: { wall: { name: "Admin renamed" } }
    assert_redirected_to wall_path("vw-spray")
  end
end
