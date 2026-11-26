if Rails.env.development? && Wall.none?
  wall = Wall.new(name: "Main cave · demo")
  wall.image.attach(
    io: File.open(Rails.root.join("test/fixtures/files/demo-wall.png")),
    filename: "demo-wall.png",
    content_type: "image/png"
  )
  wall.save!
  run = wall.analysis_runs.create!(run_type: :initial, status: :pending)
  ParseWallJob.perform_now(run.id)
end
