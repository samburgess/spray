require "base64"

module Intelligence
  class OpenaiProvider
    def provider_name = "openai"
    def model_name = ENV.fetch("INTELLIGENCE_MODEL", "gpt-5.4")

    def parse_wall(image_bytes:, content_type:, prompt:)
      key = ENV["OPENAI_API_KEY"].presence || raise(ArgumentError, "OPENAI_API_KEY is not configured.")
      response = HttpClient.post_json(
        "https://api.openai.com/v1/responses",
        headers: { "Authorization" => "Bearer #{key}" },
        body: {
          model: model_name,
          store: false,
          input: [ {
            role: "user",
            content: [
              { type: "input_text", text: prompt },
              {
                type: "input_image",
                image_url: "data:#{content_type};base64,#{Base64.strict_encode64(image_bytes)}",
                detail: "original"
              }
            ]
          } ],
          text: {
            format: {
              type: "json_schema",
              name: "spray_wall_hold_map",
              strict: true,
              schema: Provider.result_schema
            }
          }
        }
      )

      text = response.fetch("output", []).flat_map { |item| item.fetch("content", []) }
        .find { |item| item["type"] == "output_text" }&.fetch("text", nil)
      raise InvalidResponse, "OpenAI returned no hold map." if text.blank?

      JSON.parse(text)
    rescue JSON::ParserError
      raise InvalidResponse, "OpenAI returned invalid hold-map JSON."
    end
  end
end
