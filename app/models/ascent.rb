class Ascent < ApplicationRecord
  belongs_to :user
  belongs_to :route, polymorphic: true

  validates :notes, length: { maximum: 2000 }
  validates :suggested_grade, inclusion: { in: ->(ascent) { ascent.route.class.const_get(:GRADES) } }, allow_nil: true
  before_validation :normalize_optional_fields

  private

  def normalize_optional_fields
    self.notes = notes&.strip.presence
    self.suggested_grade = suggested_grade&.strip.presence
  end
end
