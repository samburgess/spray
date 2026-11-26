class AnalysisRunsController < ApplicationController
  def create
    wall = Wall.find(params[:wall_id])
    instruction = params.require(:analysis_run).permit(:instruction)[:instruction].to_s.strip

    if instruction.blank?
      redirect_to wall, alert: "Describe what should change before asking for another pass."
      return
    end

    run = wall.analysis_runs.create!(
      run_type: :refinement,
      status: :pending,
      instruction: instruction
    )
    wall.update!(status: :processing, last_error: nil)
    ParseWallJob.perform_later(run.id)
    redirect_to wall, notice: "Feedback sent. The hold map is being revised."
  end
end
