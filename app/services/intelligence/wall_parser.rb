module Intelligence
  class WallParser
    def initialize(wall:, analysis_run:)
      @wall = wall
      @analysis_run = analysis_run
    end

    def call
      provider = Provider.build
      parsed = provider.parse_wall(
        image_bytes: @wall.image.download,
        content_type: @wall.image.blob.content_type,
        prompt: prompt
      )

      parsed.deep_stringify_keys.merge(
        "provider" => provider.provider_name,
        "model" => provider.model_name
      )
    end

    private

    def prompt
      <<~PROMPT
        You are creating an exact digital hold map for a climbing spray wall.

        Identify every distinct usable climbing hold in the supplied image. Return the complete wall map, not only uncertain items.

        Rules:
        - Coordinates must be normalized from 0 to 1000 relative to the image: x increases left-to-right and y increases top-to-bottom.
        - Trace each hold with a concise polygon of 4 to 16 points.
        - A small jib physically mounted on a larger hold should normally be treated as part of that larger hold, producing one combined hold polygon.
        - Do not identify bolt heads, screw heads, wall seams, shadows, tape, logos, or chalk marks as holds.
        - Large wall volumes are surfaces, not holds by themselves. Holds mounted on a volume remain distinct holds.
        - Mark uncertain=true whenever adjacent holds may be touching, a jib relationship is ambiguous, an edge is occluded, or an item may not be a hold.
        - For every uncertain item, write a short, concrete question for the wall administrator in uncertainty_reason.
        - For accepted items, return an empty uncertainty_reason. If color is unknown, return an empty color_hint.
        - confidence is a number from 0 to 1.
        - Preserve stable_key values from the existing map whenever the same physical hold remains. New holds get the next unused H### key.

        #{revision_context}

        Return only data matching the requested schema.
      PROMPT
    end

    def revision_context
      return "This is the first pass; there is no existing hold map." if @analysis_run.initial?

      current = @wall.holds.map do |hold|
        {
          stable_key: hold.stable_key,
          polygon: hold.polygon,
          bounding_box: hold.bounding_box,
          confidence: hold.confidence.to_f,
          uncertain: hold.uncertain?,
          uncertainty_reason: hold.uncertainty_reason
        }
      end

      <<~CONTEXT
        This is a correction pass.
        Existing hold map: #{JSON.generate(holds: current)}
        Administrator feedback: #{@analysis_run.instruction}

        Apply the feedback to the image and existing map. Return a complete corrected map. Resolve only what the feedback supports; keep any remaining ambiguity marked uncertain with a new, specific question.
      CONTEXT
    end
  end
end
