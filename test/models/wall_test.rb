require "test_helper"

class WallTest < ActiveSupport::TestCase
  test "loads the reviewed map and matching image" do
    wall = Wall.find("vw-spray")

    assert_equal "VW Spray", wall.name
    assert_equal 4032, wall.image_width
    assert_equal 3024, wall.image_height
    assert_equal 522, wall.holds.size
    assert_equal wall.holds.size, wall.holds.map(&:id).uniq.size
    assert wall.holds.any? { |hold| hold.polygon.length > 24 }
    assert wall.holds.any? { |hold| hold.polygon.flatten.max > 1000 }
  end

  test "rejects unknown walls" do
    assert_raises(Wall::NotFound) { Wall.find("unknown") }
  end
end
