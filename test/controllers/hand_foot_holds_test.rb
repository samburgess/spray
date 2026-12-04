require "test_helper"

class HandFootHoldsTest < ActionDispatch::IntegrationTest
  setup { sign_in_as_google }

  test "saves regular holds and returns them when the boulder is loaded again" do
    post wall_boulders_url("vw-spray"), params: {
      boulder: { name: "Regular holds", grade: "V2", start_hold_ids: %w[H0001], hand_foot_hold_ids: %w[H0002 H0003] }
    }, as: :json

    assert_response :created
    id = response.parsed_body.fetch("id")
    assert_equal %w[H0002 H0003], Boulder.find(id).reload.hand_foot_hold_ids

    get wall_boulders_url("vw-spray"), as: :json
    saved = response.parsed_body.find { |boulder| boulder["id"] == id }
    assert_equal %w[H0002 H0003], saved["hand_foot_hold_ids"]
    assert_equal [], saved["finish_hold_ids"]
    assert_equal [], saved["feet_only_hold_ids"]
  end

  test "regular holds cannot belong to another role or reference unknown holds" do
    [ %w[H0001], %w[H9999], %w[H0002 H0002] ].each do |holds|
      assert_no_difference -> { Boulder.count } do
        post wall_boulders_url("vw-spray"), params: {
          boulder: { name: "Invalid regular holds", grade: "V2", start_hold_ids: %w[H0001], hand_foot_hold_ids: holds }
        }, as: :json
      end
      assert_response :unprocessable_entity
    end
  end

  test "regular holds do not replace the required start hold" do
    post wall_boulders_url("vw-spray"), params: {
      boulder: { name: "Missing start", grade: "V2", hand_foot_hold_ids: %w[H0002] }
    }, as: :json
    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any? { |error| error.include?("start hold") }
  end

  test "regular hand and foot holds are the default on the wall" do
    get wall_url("vw-spray")
    assert_response :success
    assert_select 'button[data-role="handFoot"]', count: 0
    assert_select ".drawer-hint", text: /With no role selected, taps add regular hand\/foot holds/
  end
end
