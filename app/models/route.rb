class Route < ApplicationRecord
  self.abstract_class = true

  belongs_to :user, optional: true
  has_many :ascents, as: :route, dependent: :destroy
  HOLD_ROLES = %i[start_hold_ids hand_foot_hold_ids finish_hold_ids feet_only_hold_ids].freeze

  validates :name, presence: true, length: { maximum: 80 }
  validates :submitter, presence: true, length: { maximum: 60 }
  validates :grade, inclusion: { in: ->(route) { route.class.const_get(:GRADES) } }
  validates :feet_mode, inclusion: { in: %w[open set] }
  validate :valid_hold_assignments
  validate :open_feet_have_no_assignments
  before_validation :strip_text_fields

  def payload
    as_json(only: %i[id name submitter feet_mode start_hold_ids hand_foot_hold_ids finish_hold_ids feet_only_hold_ids created_at])
      .merge("grade" => average_grade, "initial_grade" => grade, "ascent_count" => ascents.size)
  end

  def average_grade
    grades = self.class.const_get(:GRADES)
    suggestions = ascents.select(&:persisted?).filter_map(&:suggested_grade)
    scores = ([ grade ] + suggestions).map { |value| grades.index(value) }
    grades[(scores.sum.to_f / scores.length).round]
  end

  private

  def open_feet_have_no_assignments
    if feet_mode == "open" && feet_only_hold_ids.present?
      errors.add(:feet_only_hold_ids, "cannot be set with open feet")
    end
  end

  def strip_text_fields
    self.name = name&.strip
    self.submitter = submitter&.strip
  end

  def valid_hold_assignments
    wall = Wall.find(wall_id)
    valid_ids = wall.holds.map(&:id)
    all_ids = []

    HOLD_ROLES.each do |role|
      ids = public_send(role)
      unless ids.is_a?(Array) && ids.all? { |id| id.is_a?(String) }
        errors.add(role, "must contain holds from this wall")
        next
      end

      errors.add(role, "must contain holds from this wall") unless ids.all? { |id| valid_ids.include?(id) }
      errors.add(role, "cannot contain duplicate holds") if ids.uniq.length != ids.length
      all_ids.concat(ids)
    end

    errors.add(:start_hold_ids, "must include at least one start hold") if start_hold_ids.blank?
    errors.add(:base, "a hold can only have one role") if all_ids.uniq.length != all_ids.length
  rescue Wall::NotFound
    errors.add(:wall_id, "does not match a wall")
  end
end
