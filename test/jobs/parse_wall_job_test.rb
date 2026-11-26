require "test_helper"

class ParseWallJobTest < ActiveJob::TestCase
  setup do
    @wall = walls(:one)
    @wall.image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/real-spray-wall.jpeg")),
      filename: "real-spray-wall.jpeg",
      content_type: "image/jpeg"
    )
  end

  test "creates an initial map with uncertainty questions" do
    run = @wall.analysis_runs.create!(run_type: :initial, status: :pending)

    ParseWallJob.perform_now(run.id)

    assert @wall.reload.needs_review?
    assert_equal 14, @wall.holds.count
    assert_equal 2, @wall.holds.uncertain.count
    assert run.reload.completed?
  end

  test "applies administrator feedback as a complete replacement" do
    run = @wall.analysis_runs.create!(
      run_type: :refinement,
      status: :pending,
      instruction: "The black jib belongs to the large purple hold."
    )

    ParseWallJob.perform_now(run.id)

    assert_equal 13, @wall.holds.count
    assert_equal 0, @wall.holds.uncertain.count
    assert_not @wall.holds.exists?(stable_key: "H006")
  end
end
