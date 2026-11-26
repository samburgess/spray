class ParseWallJob < ApplicationJob
  queue_as :default

  def perform(analysis_run_id)
    run = AnalysisRun.find(analysis_run_id)
    wall = run.wall
    run.update!(status: :running)
    wall.update!(status: :processing, last_error: nil)

    response = Intelligence::WallParser.new(wall:, analysis_run: run).call
    Analysis::ApplyResult.new(wall:, result: response).call

    run.update!(
      status: :completed,
      provider: response.fetch("provider"),
      provider_model: response.fetch("model"),
      result: response,
      completed_at: Time.current
    )
    wall.update!(
      status: :needs_review,
      parse_revision_count: wall.parse_revision_count + 1,
      last_error: nil
    )
  rescue StandardError => error
    Rails.error.report(error)
    run&.update(status: :failed, error: error.message, completed_at: Time.current)
    wall&.update(status: :failed, last_error: error.message)
  end
end
