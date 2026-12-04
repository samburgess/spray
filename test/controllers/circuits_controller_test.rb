require "test_helper"

class CircuitsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as_google }

  test "creates a circuit under the signed-in user and keeps lists separate" do
    boulder = Boulder.create!(wall_id: "vw-spray", name: "Boulder", grade: "V1", submitter: "Alex", start_hold_ids: %w[H0001])
    assert_difference -> { Circuit.count }, 1 do
      assert_no_difference -> { Boulder.count } do
        post wall_circuits_url("vw-spray"), params: {
          circuit: { name: "  Endurance lap  ", grade: "5.10a", submitter: "Spoofed", feet_mode: "open", start_hold_ids: %w[H0002], finish_hold_ids: %w[H0003] }
        }, as: :json
      end
    end
    assert_response :created
    created = response.parsed_body
    assert_equal "Endurance lap", created["name"]
    assert_equal "Alex Climber", created["submitter"]
    assert_equal "open", created["feet_mode"]
    assert_empty created["feet_only_hold_ids"]
    assert_equal User.find_by!(uid: "google-user-123"), Circuit.find(created["id"]).user

    delete logout_url
    get wall_circuits_url("vw-spray"), as: :json
    assert_response :success
    assert_equal [ "Endurance lap" ], response.parsed_body.map { |route| route["name"] }
    get wall_boulders_url("vw-spray"), as: :json
    assert_equal [ boulder.id ], response.parsed_body.map { |route| route["id"] }
    assert_equal [ "Boulder" ], response.parsed_body.map { |route| route["name"] }
  end

  test "rejects feet assignments on open-feet circuits" do
    assert_no_difference -> { Circuit.count } do
      post wall_circuits_url("vw-spray"), params: {
        circuit: { name: "Open", grade: "5.9", feet_mode: "open", start_hold_ids: %w[H0001], feet_only_hold_ids: %w[H0002] }
      }, as: :json
    end
    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any? { |error| error.include?("open feet") }
  end

  test "saves set-feet circuits with feet-only holds" do
    post wall_circuits_url("vw-spray"), params: {
      circuit: { name: "Set", grade: "5.10b", feet_mode: "set", start_hold_ids: %w[H0001], feet_only_hold_ids: %w[H0002] }
    }, as: :json
    assert_response :created
    assert_equal "set", response.parsed_body["feet_mode"]
    assert_equal %w[H0002], response.parsed_body["feet_only_hold_ids"]
  end

  test "requires sign in to create circuits" do
    delete logout_url
    assert_no_difference -> { Circuit.count } do
      post wall_circuits_url("vw-spray"), params: {
        circuit: { name: "Anonymous", grade: "5.8", start_hold_ids: %w[H0001] }
      }, as: :json
    end
    assert_response :unauthorized
  end

  test "rejects unknown walls on both endpoints" do
    get wall_circuits_url("unknown"), as: :json
    assert_response :not_found
    post wall_circuits_url("unknown"), params: { circuit: { name: "Unknown" } }, as: :json
    assert_response :not_found
  end

  test "rejects boulder grades on circuits" do
    post wall_circuits_url("vw-spray"), params: {
      circuit: { name: "Wrong scale", grade: "V3", start_hold_ids: %w[H0001] }
    }, as: :json
    assert_response :unprocessable_entity
    assert response.parsed_body["errors"].any? { |error| error.include?("Grade") }
  end
end
