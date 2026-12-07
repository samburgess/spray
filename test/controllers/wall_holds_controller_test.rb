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

  test "wall admin can add a polygon and use it in the wall map" do
    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))
    vertices = [ [ 10, 10 ], [ 50, 10 ], [ 30, 50 ] ]
    original_count = @wall.holds.size

    post wall_new_hold_polygon_path(@wall.id), params: { polygon: vertices }, as: :json
    assert_response :created
    hold_id = response.parsed_body.fetch("id")
    assert_equal vertices, response.parsed_body.fetch("polygon")
    assert_equal original_count + 1, Wall.find(@wall.id).holds.size

    get wall_path(@wall.id)
    assert_select "g[data-hold-key=?] polygon[points='10,10 50,10 30,50']", hold_id
    get map_wall_path(@wall.id)
    assert_equal original_count + 1, response.parsed_body.fetch("hold_count")
    assert_equal vertices, response.parsed_body.fetch("holds").last.fetch("polygon")
  end

  test "adding polygons requires admin access and valid points" do
    post wall_new_hold_polygon_path(@wall.id), params: { polygon: @polygon }, as: :json
    assert_response :forbidden

    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))
    post wall_new_hold_polygon_path(@wall.id), params: { polygon: [ [ 0, 0 ], [ 1, 1 ] ] }, as: :json
    assert_response :unprocessable_entity
  end

  test "wall admin can delete a polygon without changing the source JSON" do
    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))

    delete wall_hold_url(@wall.id, @hold.id)
    assert_response :no_content
    assert_not_includes Wall.find(@wall.id).holds.map(&:id), @hold.id
    assert WallHoldEdit.find_by!(wall_id: @wall.id, hold_id: @hold.id).deleted?

    get map_wall_url(@wall.id)
    assert_not_includes response.parsed_body.fetch("holds").map { |hold| hold.fetch("id") }, @hold.id
    assert_equal @source, @wall.map_path.binread
  end

  test "deleted new polygons do not reuse their hold IDs" do
    sign_in_as_google
    WallAdmin.create!(wall_id: @wall.id, user: User.find_by!(email: "alex@example.com"))
    vertices = [ [ 10, 10 ], [ 50, 10 ], [ 30, 50 ] ]

    post wall_new_hold_polygon_path(@wall.id), params: { polygon: vertices }, as: :json
    deleted_id = response.parsed_body.fetch("id")
    delete wall_hold_url(@wall.id, deleted_id)
    assert_response :no_content
    post wall_new_hold_polygon_path(@wall.id), params: { polygon: vertices }, as: :json
    assert_response :created
    assert_operator response.parsed_body.fetch("id").delete_prefix("H").to_i, :>, deleted_id.delete_prefix("H").to_i
  end

  test "deleting polygons requires admin access" do
    delete wall_hold_url(@wall.id, @hold.id)
    assert_response :forbidden
    assert_includes Wall.find(@wall.id).holds.map(&:id), @hold.id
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
