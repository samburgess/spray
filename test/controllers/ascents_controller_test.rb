require "test_helper"

class AscentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as_google
    @user = User.find_by!(uid: "google-user-123")
    @boulder = Boulder.create!(wall_id: "vw-spray", user: @user, submitter: @user.name,
      name: "The Line", grade: "V2", start_hold_ids: %w[H0001])
    @circuit = Circuit.create!(wall_id: "vw-spray", user: @user, submitter: @user.name,
      name: "Long Line", grade: "5.10a", start_hold_ids: %w[H0002])
  end

  test "logs an ascent with optional fields and shows it on the route and user pages" do
    assert_difference -> { Ascent.count }, 1 do
      post wall_boulder_ascents_url("vw-spray", @boulder), params: {
        ascent: { notes: "  Fun moves  ", suggested_grade: "V4" }
      }
    end
    assert_response :created
    assert_equal "V3", response.parsed_body["grade"]
    assert_equal 1, response.parsed_body["ascent_count"]
    ascent = Ascent.last
    assert_equal @user, ascent.user
    assert_equal @boulder, ascent.route
    assert_equal "Fun moves", ascent.notes
    assert_equal "V3", @boulder.reload.average_grade

    get wall_boulder_url("vw-spray", @boulder)
    assert_response :success
    assert_select "h1", "The Line"
    assert_select "article", text: /Fun moves/
    assert_select "main form", count: 0

    get user_url(@user)
    assert_response :success
    assert_select "article a[href='#{wall_boulder_path("vw-spray", @boulder)}']", "The Line"
  end

  test "allows an ascent without notes or a suggested grade" do
    post wall_circuit_ascents_url("vw-spray", @circuit), params: { ascent: {} }
    assert_response :created
    assert_nil Ascent.last.notes
    assert_nil Ascent.last.suggested_grade
    assert_equal "5.10a", @circuit.average_grade
  end

  test "rejects a grade from the wrong route scale" do
    assert_no_difference -> { Ascent.count } do
      post wall_circuit_ascents_url("vw-spray", @circuit), params: { ascent: { suggested_grade: "V4" } }
    end
    assert_response :unprocessable_entity
    assert_includes response.parsed_body["errors"].join(" "), "Suggested grade"
  end

  test "requires sign in to log an ascent" do
    delete logout_url
    assert_no_difference -> { Ascent.count } do
      post wall_boulder_ascents_url("vw-spray", @boulder), params: { ascent: { suggested_grade: "V4" } }
    end
    assert_response :unauthorized
  end

  test "route API reports averaged grade and preserves the listing grade" do
    @boulder.ascents.create!(user: @user, suggested_grade: "V4")
    get wall_boulders_url("vw-spray"), as: :json
    route = response.parsed_body.find { |item| item["id"] == @boulder.id }
    assert_equal "V3", route["grade"]
    assert_equal "V2", route["initial_grade"]
    assert_equal 1, route["ascent_count"]
    assert_equal wall_boulder_path("vw-spray", @boulder), route["detail_url"]
    assert_equal wall_boulder_ascents_path("vw-spray", @boulder), route["ascents_url"]
    assert_equal true, route["can_log_ascent"]
  end
end
