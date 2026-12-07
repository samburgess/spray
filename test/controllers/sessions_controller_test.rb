require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "Google sign-in uses a full page navigation" do
    client_id = ENV["GOOGLE_CLIENT_ID"]
    client_secret = ENV["GOOGLE_CLIENT_SECRET"]
    ENV["GOOGLE_CLIENT_ID"] = "test-client"
    ENV["GOOGLE_CLIENT_SECRET"] = "test-secret"

    get login_url
    assert_response :success
    assert_select "title", "Sign in · Spray"
    assert_select "p", "Spray account"
    assert_select "form[action='/auth/google_oauth2'][data-turbo='false']"
  ensure
    ENV["GOOGLE_CLIENT_ID"] = client_id
    ENV["GOOGLE_CLIENT_SECRET"] = client_secret
  end

  test "signs in through Google and returns to the wall" do
    get login_url(return_to: wall_path("vw-spray"))
    assert_response :success

    assert_difference -> { User.count }, 1 do
      sign_in_as_google
    end

    assert_redirected_to wall_path("vw-spray")
    follow_redirect!
    assert_select "a[aria-label='Your profile'][href=?]", user_path(User.find_by!(uid: "google-user-123"))
    assert_select "button[aria-controls='add-boulder-drawer']"
    assert_no_match(/Signed in as/, response.body)
  end

  test "reuses the Google account when signing in again" do
    sign_in_as_google
    delete logout_url
    assert_redirected_to walls_url

    assert_no_difference -> { User.count } do
      sign_in_as_google(name: "Alex Updated")
    end
    assert_equal "Alex Updated", User.find_by!(uid: "google-user-123").name
  end

  test "grants VW 40 to its initial admin on signup and respects later revocation" do
    sign_in_as_google(email: "SABurgess239@gmail.com")
    user = User.find_by!(uid: "google-user-123")
    assert_equal [ "spray-wall-2" ], user.wall_admins.pluck(:wall_id)
    assert_equal "VW 40", Wall.find("spray-wall-2").name

    user.wall_admins.find_by!(wall_id: "spray-wall-2").destroy!
    delete logout_url
    sign_in_as_google(email: "saburgess239@gmail.com")
    assert_empty user.wall_admins.reload

    delete logout_url
    sign_in_as_google(uid: "another-user")
    assert_empty User.find_by!(uid: "another-user").wall_admins
  end

  test "does not accept an external return destination" do
    get login_url(return_to: "//evil.example")
    sign_in_as_google
    assert_redirected_to walls_url
  end

  test "rejects a callback without Google identity" do
    get "/auth/google_oauth2/callback"
    assert_redirected_to "/auth/failure?message=csrf_detected&strategy=google_oauth2"
    follow_redirect!
    assert_redirected_to login_url
    assert_equal 0, User.count
  end
end
