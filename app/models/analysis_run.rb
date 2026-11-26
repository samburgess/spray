class AnalysisRun < ApplicationRecord
  belongs_to :wall

  enum :run_type, { initial: 0, refinement: 1 }
  enum :status, { pending: 0, running: 1, completed: 2, failed: 3 }

  validates :instruction, length: { maximum: 4_000 }, allow_blank: true
end
