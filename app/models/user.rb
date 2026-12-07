class User < ApplicationRecord
  has_many :boulders, dependent: :nullify
  has_many :circuits, dependent: :nullify
  has_many :wall_admins, dependent: :destroy
  has_many :ascents, dependent: :destroy

  after_create :grant_initial_vw_40_access, if: -> { provider == "google_oauth2" && email.casecmp?("saburgess239@gmail.com") }

  def admin?
    admin_email = ENV["SITE_ADMIN_EMAIL"].to_s.strip
    provider == "google_oauth2" && admin_email.present? && email&.casecmp?(admin_email)
  end

  def admin_of?(wall)
    admin? || wall_admins.exists?(wall_id: wall.id)
  end

  validates :provider, inclusion: { in: %w[google_oauth2] }
  validates :uid, :name, :email, presence: true
  validates :uid, uniqueness: { scope: :provider }
  validates :name, length: { maximum: 80 }
  validates :email, length: { maximum: 254 }

  private

  def grant_initial_vw_40_access
    wall_admins.create!(wall_id: "spray-wall-2")
  end
end
