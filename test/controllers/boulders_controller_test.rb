require "test_helper"

class BouldersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as_google }
  test "creates a shared boulder and lists it for its wall" do
    assert_difference -> { Boulder.count }, 1 do
      post wall_boulders_url("vw-spray"), params: {
        boulder: {
          name: "  The Traverse  ", grade: "V4", submitter: "  Spoofed submitter  ",
          start_hold_ids: %w[H0001 H0002], finish_hold_ids: %w[H0003], feet_only_hold_ids: %w[H0004]
        }
      }, as: :json
    end

    assert_response :created
    created = response.parsed_body
    assert_equal "The Traverse", created["name"]
    assert_equal "Alex Climber", created["submitter"]
    assert_equal User.find_by!(uid: "google-user-123").id, Boulder.find(created["id"]).user_id
    assert_equal %w[H0001 H0002], created["start_hold_ids"]
    assert_equal %w[H0003], created["finish_hold_ids"]
    assert_equal %w[H0004], created["feet_only_hold_ids"]

    get wall_boulders_url("vw-spray"), as: :json
    assert_response :success
    assert_includes response.parsed_body.map { |boulder| boulder["id"] }, created["id"]
  end

  test "requires a start hold and a valid V grade" do
    assert_no_difference -> { Boulder.count } do
      post wall_boulders_url("vw-spray"), params: {
        boulder: { name: "No start", grade: "V19", submitter: "Sam", start_hold_ids: [] }
      }, as: :json
    end

    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any? { |error| error.include?("start") }
    assert response.parsed_body["errors"].any? { |error| error.include?("Grade") }
  end

  test "allows a boulder without finish or feet-only holds" do
    post wall_boulders_url("vw-spray"), params: {
      boulder: { name: "Open finish", grade: "V0", submitter: "Sam", start_hold_ids: %w[H0001] }
    }, as: :json

    assert_response :created
    assert_equal [], response.parsed_body["finish_hold_ids"]
    assert_equal [], response.parsed_body["feet_only_hold_ids"]
  end

  test "rejects holds outside the wall and overlapping roles" do
    assert_no_difference -> { Boulder.count } do
      post wall_boulders_url("vw-spray"), params: {
        boulder: {
          name: "Invalid holds", grade: "V2", submitter: "Sam",
          start_hold_ids: %w[H0001 H9999], finish_hold_ids: %w[H0001], feet_only_hold_ids: []
        }
      }, as: :json
    end

    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any? { |error| error.include?("holds from this wall") }
    assert response.parsed_body["errors"].any? { |error| error.include?("one role") }
  end

  test "does not create boulders for an unknown wall" do
    post wall_boulders_url("unknown"), params: {
      boulder: { name: "Unknown", grade: "V1", submitter: "Sam", start_hold_ids: %w[H0001] }
    }, as: :json

    assert_response :not_found
  end

  test "guests can list boulders but cannot create them" do
    delete logout_url
    get wall_boulders_url("vw-spray"), as: :json
    assert_response :success

    post wall_boulders_url("vw-spray"), params: {
      boulder: { name: "Guest", grade: "V1", start_hold_ids: %w[H0001] }
    }, as: :json
    assert_response :unauthorized
    assert_equal 0, Boulder.where(name: "Guest").count
  end

  test "submitter can edit boulder details and hold roles" do
    boulder = Boulder.create!(wall_id: "vw-spray", user: User.find_by!(uid: "google-user-123"),
      submitter: "Alex Climber", name: "Before", grade: "V2", start_hold_ids: %w[H0001])

    patch wall_boulder_url("vw-spray", boulder), params: { boulder: {
      name: "After", grade: "V3", feet_mode: "open", start_hold_ids: %w[H0002],
      hand_foot_hold_ids: %w[H0003], finish_hold_ids: %w[H0004], feet_only_hold_ids: []
    } }, as: :json

    assert_response :success
    assert_equal "After", boulder.reload.name
    assert_equal "V3", boulder.grade
    assert_equal %w[H0002], boulder.start_hold_ids
    assert_equal %w[H0003], boulder.hand_foot_hold_ids
    assert_equal %w[H0004], boulder.finish_hold_ids
    assert_equal "open", boulder.feet_mode
    assert response.parsed_body["editable"]
  end

  test "other users and guests cannot edit a boulder" do
    boulder = Boulder.create!(wall_id: "vw-spray", user: User.find_by!(uid: "google-user-123"),
      submitter: "Alex Climber", name: "Original", grade: "V2", start_hold_ids: %w[H0001])
    delete logout_url
    patch wall_boulder_url("vw-spray", boulder), params: { boulder: { name: "Guest edit" } }, as: :json
    assert_response :unauthorized

    sign_in_as_google(uid: "other-user", name: "Other Climber")
    get wall_boulders_url("vw-spray"), as: :json
    assert_equal false, response.parsed_body.find { |route| route["id"] == boulder.id }["editable"]
    patch wall_boulder_url("vw-spray", boulder), params: { boulder: { name: "Other edit" } }, as: :json
    assert_response :forbidden
    assert_equal "Original", boulder.reload.name
  end

  test "invalid edits leave the saved boulder unchanged" do
    boulder = Boulder.create!(wall_id: "vw-spray", user: User.find_by!(uid: "google-user-123"),
      submitter: "Alex Climber", name: "Original", grade: "V2", start_hold_ids: %w[H0001])
    patch wall_boulder_url("vw-spray", boulder), params: { boulder: {
      name: "Invalid", start_hold_ids: [], hand_foot_hold_ids: %w[H0002]
    } }, as: :json
    assert_response :unprocessable_entity
    assert_equal "Original", boulder.reload.name
    assert_equal %w[H0001], boulder.start_hold_ids
  end

  test "submitter can delete a boulder and its ascents" do
    boulder = Boulder.create!(wall_id: "vw-spray", user: User.find_by!(uid: "google-user-123"),
      submitter: "Alex Climber", name: "To delete", grade: "V2", start_hold_ids: %w[H0001])
    Ascent.create!(route: boulder, user: boulder.user)

    assert_difference -> { Boulder.count }, -1 do
      assert_difference -> { Ascent.count }, -1 do
        delete wall_boulder_url("vw-spray", boulder), as: :json
      end
    end
    assert_response :no_content
  end

  test "other users and guests cannot delete a boulder" do
    boulder = Boulder.create!(wall_id: "vw-spray", user: User.find_by!(uid: "google-user-123"),
      submitter: "Alex Climber", name: "Keep", grade: "V2", start_hold_ids: %w[H0001])
    delete logout_url
    assert_no_difference -> { Boulder.count } do
      delete wall_boulder_url("vw-spray", boulder), as: :json
    end
    assert_response :unauthorized

    sign_in_as_google(uid: "other-user", name: "Other Climber")
    assert_no_difference -> { Boulder.count } do
      delete wall_boulder_url("vw-spray", boulder), as: :json
    end
    assert_response :forbidden
    assert_equal "Keep", boulder.reload.name
  end
end
