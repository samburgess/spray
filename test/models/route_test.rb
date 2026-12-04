require "test_helper"

class RouteTest < ActiveSupport::TestCase
  [ Boulder, Circuit ].each do |model|
    valid_grade = model == Boulder ? "V2" : "5.10b"
    invalid_grade = model == Boulder ? "5.10b" : "V2"

    test "#{model} validates both feet modes and defaults to set" do
      route = model.new(wall_id: "vw-spray", name: "Route", submitter: "Alex", grade: valid_grade, start_hold_ids: %w[H0001], feet_only_hold_ids: %w[H0002])
      assert_equal "set", route.feet_mode
      assert route.valid?
      route.feet_mode = "open"
      assert_not route.valid?
      assert_includes route.errors[:feet_only_hold_ids], "cannot be set with open feet"
      route.feet_only_hold_ids = []
      assert route.valid?
      route.feet_mode = "invalid"
      assert_not route.valid?
      assert route.errors[:feet_mode].any?
    end

    test "#{model} validates holds and grade" do
      route = model.new(wall_id: "vw-spray", name: "Route", submitter: "Alex", grade: invalid_grade, start_hold_ids: [])
      assert_not route.valid?
      assert route.errors[:grade].any?
      assert route.errors[:start_hold_ids].any?
      route.grade = valid_grade
      route.start_hold_ids = %w[H0001 H0001 H9999]
      route.finish_hold_ids = %w[H0001]
      assert_not route.valid?
      assert_includes route.errors[:start_hold_ids], "must contain holds from this wall"
      assert_includes route.errors[:start_hold_ids], "cannot contain duplicate holds"
      assert_includes route.errors[:base], "a hold can only have one role"
    end
  end

  test "circuit grades span 5.8 through 5.15d in climbing order" do
    assert_equal "5.8", Circuit::GRADES.first
    assert_equal "5.15d", Circuit::GRADES.last
    assert_operator Circuit::GRADES.index("5.10a"), :>, Circuit::GRADES.index("5.9")
    assert_operator Circuit::GRADES.index("5.11a"), :>, Circuit::GRADES.index("5.10d")
  end

  test "boulder grades include V18 but stop before V19" do
    assert_equal "V18", Boulder::GRADES.last
    route = Boulder.new(wall_id: "vw-spray", name: "Hard boulder", submitter: "Alex", grade: "V18", start_hold_ids: %w[H0001])
    assert route.valid?
    route.grade = "V19"
    assert_not route.valid?
  end
end
