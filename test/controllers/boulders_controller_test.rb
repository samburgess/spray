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
        boulder: { name: "No start", grade: "V18", submitter: "Sam", start_hold_ids: [] }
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
end
