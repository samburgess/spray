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
        - Include only holds whose complete outer silhouette is visible. Omit every hold that touches or crosses an image edge, even if most of it is visible.
        - Trace the visible outer silhouette of each hold with 8 to 24 polygon points. Never return an axis-aligned bounding rectangle as the polygon.
        - bounding_box must be [top, left, bottom, right] and tightly enclose the polygon.
        - A small jib physically mounted on a larger hold should normally be treated as part of that larger hold. Return one hold whose polygon traces the combined unit's outer silhouette; do not trace the internal jib boundary as another hold.
        - Do not identify bolt heads, screw heads, wall seams, shadows, tape, logos, or chalk marks as holds.
        - Large wall volumes are surfaces, not holds by themselves. Holds mounted on a volume remain distinct holds.
        - Mark uncertain=true whenever adjacent holds may be touching, a jib relationship is ambiguous, an interior edge is occluded, or an item may not be a hold. Edge-clipped holds are omitted, not marked uncertain.
        - For every uncertain item, write a short, concrete question for the wall administrator in uncertainty_reason.
        - For accepted items, return an empty uncertainty_reason. If color is unknown, return an empty color_hint.
        - confidence is a number from 0 to 1 and reflects confidence in both the hold's existence and its polygon geometry.
        - On the first pass, assign H### stable keys in reading order: top-to-bottom, then left-to-right when heights are similar.
        - Preserve stable_key values from the existing map whenever the same physical hold remains. New holds get the next unused H### key.

        Before responding, verify that every included hold is fully in frame, every physical hold appears exactly once, every polygon has 8 to 24 points, all coordinates are within 0 to 1000, every bounding box encloses its polygon, and every uncertain hold has one specific administrator question.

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
