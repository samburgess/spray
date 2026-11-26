require "base64"
require "cgi"

module Intelligence
  class OpenaiProvider
    def provider_name = "openai"
    def model_name = Configuration.model_name(provider: provider_name)

    def check_model!
      HttpClient.get_json(
        "https://api.openai.com/v1/models/#{CGI.escape(model_name)}",
        headers: authorization_headers
      )
      true
    rescue InvalidResponse => error
      raise InvalidResponse, "OpenAI model #{model_name.inspect} is unavailable: #{error.message} " \
        "Update INTELLIGENCE_MODEL to a current vision model."
    end

    def parse_wall(image_bytes:, content_type:, prompt:)
      api_key
      response = HttpClient.post_json(
        "https://api.openai.com/v1/responses",
        headers: authorization_headers,
        body: {
          model: model_name,
          store: false,
          reasoning: { effort: Configuration.reasoning_effort },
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

    private

    def api_key
      ENV["OPENAI_API_KEY"].presence || raise(ArgumentError, "OPENAI_API_KEY is not configured.")
    end

    def authorization_headers
      { "Authorization" => "Bearer #{api_key}" }
    end
  end
end
