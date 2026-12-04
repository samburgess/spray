class WallAdmin < ApplicationRecord
  belongs_to :user

  validates :wall_id, presence: true, uniqueness: { scope: :user_id }
  validate :wall_exists

  private

  def wall_exists
    Wall.find(wall_id)
  rescue Wall::NotFound
    errors.add(:wall_id, "does not exist")
  end
end
