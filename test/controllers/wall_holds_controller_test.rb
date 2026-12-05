require "test_helper"

class WallHoldsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @wall = Wall.find("vw-spray")
    @hold = @wall.holds.first
    @source = @wall.map_path.binread
    @polygon = @hold.polygon.map(&:dup)
    @polygon[0] = [ @polygon[0][0] + 1, @polygon[0][1] + 1 ]
  end

  test "wall admin can save a polygon and export the edited JSON" do
    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))

    get wall_url(@wall.id)
    assert_select "button[data-action='wall-polygons#start']", text: "Edit polygons"

    patch wall_hold_url(@wall.id, @hold.id), params: { polygon: @polygon }, as: :json
    assert_response :success
    assert_equal @polygon, response.parsed_body.fetch("polygon")
    assert_equal @polygon, Wall.find(@wall.id).holds.first.polygon

    get map_wall_url(@wall.id)
    assert_response :success
    exported = JSON.parse(response.body)
    assert_equal @polygon, exported.fetch("holds").first.fetch("polygon")
    assert_equal @source, @wall.map_path.binread

    patch wall_hold_url(@wall.id, @hold.id), params: { polygon: @hold.polygon }, as: :json
    assert_response :success
    assert_equal @hold.polygon, Wall.find(@wall.id).holds.first.polygon
    assert_equal 1, WallHoldEdit.where(wall_id: @wall.id, hold_id: @hold.id).count
  end

  test "only wall admins can edit polygons" do
    patch wall_hold_url(@wall.id, @hold.id), params: { polygon: @polygon }, as: :json
    assert_response :forbidden

    sign_in_as_google
    get wall_url(@wall.id)
    assert_select "button[data-action='wall-polygons#start']", count: 0
    patch wall_hold_url(@wall.id, @hold.id), params: { polygon: @polygon }, as: :json
    assert_response :forbidden
    assert_not WallHoldEdit.exists?(wall_id: @wall.id, hold_id: @hold.id)
  end

  test "rejects invalid coordinates and unknown holds" do
    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))

    patch wall_hold_url(@wall.id, @hold.id), params: { polygon: [ [ -1, 0 ], [ 1, 1 ], [ 2, 2 ] ] }, as: :json
    assert_response :unprocessable_entity
    assert_not WallHoldEdit.exists?(wall_id: @wall.id, hold_id: @hold.id)

    patch wall_hold_url(@wall.id, "H9999"), params: { polygon: @polygon }, as: :json
    assert_response :not_found
  end
end
