module Intelligence
  class Provider
    class << self
      def build
        case configured_name
        when "gemini" then GeminiProvider.new
        when "openai" then OpenaiProvider.new
        when "mock" then MockProvider.new
        else
          raise ArgumentError, "Unsupported INTELLIGENCE_PROVIDER: #{configured_name.inspect}"
        end
      end

      def configured_name
        Configuration.provider_name
      end

      def result_schema
        {
          type: "object",
          additionalProperties: false,
          required: [ "holds" ],
          properties: {
            holds: {
              type: "array",
              items: {
                type: "object",
                additionalProperties: false,
                required: %w[stable_key polygon bounding_box confidence uncertain uncertainty_reason color_hint],
                properties: {
                  stable_key: { type: "string" },
                  polygon: {
                    type: "array",
                    description: "Eight to twenty-four normalized [x, y] points tracing the hold's outer silhouette, never a bounding rectangle.",
                    minItems: 8,
                    maxItems: 24,
                    items: {
                      type: "array",
                      minItems: 2,
                      maxItems: 2,
                      items: { type: "number", minimum: 0, maximum: 1000 }
                    }
                  },
                  bounding_box: {
                    type: "array",
                    description: "Tight [top, left, bottom, right] bounds around the polygon in normalized coordinates.",
                    minItems: 4,
                    maxItems: 4,
                    items: { type: "number", minimum: 0, maximum: 1000 }
                  },
                  confidence: { type: "number", minimum: 0, maximum: 1 },
                  uncertain: { type: "boolean" },
                  uncertainty_reason: { type: "string" },
                  color_hint: { type: "string" }
                }
              }
            }
          }
        }
      end
    end
  end
end
