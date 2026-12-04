class Boulder < ApplicationRecord
  belongs_to :user, optional: true
  GRADES = (0..17).map { |number| "V#{number}" }.freeze
  HOLD_ROLES = %i[start_hold_ids finish_hold_ids feet_only_hold_ids].freeze

  validates :name, presence: true, length: { maximum: 80 }
  validates :submitter, presence: true, length: { maximum: 60 }
  validates :grade, inclusion: { in: GRADES }
  validate :valid_hold_assignments
  before_validation :strip_text_fields

  def payload
    as_json(only: %i[id name grade submitter start_hold_ids finish_hold_ids feet_only_hold_ids created_at])
  end

  private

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
