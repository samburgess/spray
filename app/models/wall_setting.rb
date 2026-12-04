class WallSetting < ApplicationRecord
  validates :wall_id, presence: true, uniqueness: true
  validates :name, presence: true, length: { maximum: 80 }
end
