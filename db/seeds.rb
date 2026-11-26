if Rails.env.development?
  wall = Wall.find_or_initialize_by(name: "Spray wall · test photo")

  if wall.new_record?
    wall.image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/real-spray-wall.jpeg")),
      filename: "real-spray-wall.jpeg",
      content_type: "image/jpeg"
    )
    wall.save!
  end

  if wall.analysis_runs.none?
    previous_provider = ENV["INTELLIGENCE_PROVIDER"]
    ENV["INTELLIGENCE_PROVIDER"] = "mock" if previous_provider.blank? && ENV["OPENAI_API_KEY"].blank?

    begin
      run = wall.analysis_runs.create!(run_type: :initial, status: :pending)
      ParseWallJob.perform_now(run.id)
    ensure
      previous_provider.nil? ? ENV.delete("INTELLIGENCE_PROVIDER") : ENV["INTELLIGENCE_PROVIDER"] = previous_provider
    end
  end
end
