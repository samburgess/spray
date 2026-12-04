require "test_helper"

class HoldTest < ActiveSupport::TestCase
  test "preserves every vertex in pixel coordinates" do
    hold = Hold.new("id" => "H0001", "polygon" => [ [ 1, 2 ], [ 2001, 1001 ], [ 3, 4 ] ])

    assert_equal "1,2 2001,1001 3,4", hold.polygon_points
  end
end
