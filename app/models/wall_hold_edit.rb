class WallHoldEdit < ApplicationRecord
  validates :wall_id, :hold_id, presence: true
  validate :valid_polygon_for_wall

  private

  def valid_polygon_for_wall
    wall = Wall.find(wall_id)
    unless wall.holds.any? { |hold| hold.id == hold_id } || hold_id == wall.next_hold_id
      errors.add(:hold_id, "does not exist")
    end
    unless wall.valid_polygon?(polygon) && polygon.size <= 1000
      errors.add(:polygon, "must have 3 to 1,000 valid vertices inside the image")
    end
  rescue Wall::NotFound
    errors.add(:wall_id, "does not exist")
  end
end
