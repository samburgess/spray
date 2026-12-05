require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(provider: "google_oauth2", uid: "profile-user", name: "Alex Climber", email: "alex@example.com")
  end

  test "back link returns to the page that opened the profile" do
    previous_path = wall_path("vw-spray", filter: "mine")

    get user_url(@user), headers: { "Referer" => "http://www.example.com#{previous_path}" }

    assert_response :success
    assert_select "a[href=?]", "http://www.example.com#{previous_path}", text: "← Back"
  end

  test "back link falls back to walls for a direct visit or an external referrer" do
    get user_url(@user)
    assert_select "a[href=?]", walls_path, text: "← Back"

    get user_url(@user), headers: { "Referer" => "https://other.example/profile" }
    assert_select "a[href=?]", walls_path, text: "← Back"
  end

  test "back link does not point back to the same profile" do
    get user_url(@user), headers: { "Referer" => user_url(@user) }

    assert_select "a[href=?]", walls_path, text: "← Back"
  end
end
