class Hold < ApplicationRecord
  belongs_to :wall

  enum :review_state, { accepted: 0, uncertain: 1 }

  validates :stable_key, presence: true, uniqueness: { scope: :wall_id }
  validates :polygon, presence: true
  validates :confidence, numericality: { in: 0..1 }

  def polygon_points
    polygon.map { |point| Array(point).map { |value| value.to_f.clamp(0, 1000) }.join(",") }.join(" ")
  end

  def confidence_percent
    (confidence.to_f * 100).round
  end
end
