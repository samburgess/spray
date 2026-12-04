class User < ApplicationRecord
  has_many :boulders, dependent: :nullify
  has_many :circuits, dependent: :nullify

  validates :provider, inclusion: { in: %w[google_oauth2] }
  validates :uid, :name, :email, presence: true
  validates :uid, uniqueness: { scope: :provider }
  validates :name, length: { maximum: 80 }
  validates :email, length: { maximum: 254 }
end
