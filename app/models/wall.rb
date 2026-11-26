class Wall < ApplicationRecord
  has_one_attached :image
  has_many :holds, -> { order(:sort_order, :stable_key) }, dependent: :destroy
  has_many :analysis_runs, dependent: :destroy

  enum :status, { draft: 0, processing: 1, needs_review: 2, approved: 3, failed: 4 }

  validates :name, presence: true, length: { maximum: 120 }
  validate :acceptable_image

  def uncertain_holds
    holds.select(&:uncertain?)
  end

  def provider_label
    analysis_runs.completed.order(completed_at: :desc).first&.provider ||
      ENV.fetch("INTELLIGENCE_PROVIDER", Rails.env.production? ? "not configured" : "mock")
  end

  private

  def acceptable_image
    unless image.attached?
      errors.add(:image, "is required")
      return
    end

    errors.add(:image, "must be a PNG, JPEG, or WebP image") unless
      %w[image/png image/jpeg image/webp].include?(image.blob.content_type)
    errors.add(:image, "must be smaller than 20 MB") if image.blob.byte_size > 20.megabytes
  end
end
