require "test_helper"

class AnalysisRunsControllerTest < ActionDispatch::IntegrationTest
  setup do
    walls(:one).image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/demo-wall.png")),
      filename: "demo-wall.png",
      content_type: "image/png"
    )
  end

  test "queues a natural-language correction" do
    assert_enqueued_with(job: ParseWallJob) do
      post wall_analysis_runs_url(walls(:one)), params: {
        analysis_run: { instruction: "H001 is a jib attached to the larger hold." }
      }
    end

    assert_redirected_to wall_url(walls(:one))
    assert_equal "H001 is a jib attached to the larger hold.", walls(:one).analysis_runs.order(:created_at).last.instruction
  end

  test "requires correction text" do
    assert_no_enqueued_jobs do
      post wall_analysis_runs_url(walls(:one)), params: { analysis_run: { instruction: "" } }
    end

    assert_redirected_to wall_url(walls(:one))
  end
end
