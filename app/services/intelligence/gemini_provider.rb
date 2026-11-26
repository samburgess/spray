require "base64"
require "cgi"

module Intelligence
  class GeminiProvider
    def provider_name = "gemini"
    def model_name = ENV.fetch("INTELLIGENCE_MODEL", "gemini-2.5-flash")

    def parse_wall(image_bytes:, content_type:, prompt:)
      key = ENV["GEMINI_API_KEY"].presence || raise(ArgumentError, "GEMINI_API_KEY is not configured.")
      response = HttpClient.post_json(
        "https://generativelanguage.googleapis.com/v1beta/models/#{model_name}:generateContent?key=#{CGI.escape(key)}",
        headers: {},
        body: {
          contents: [ {
            role: "user",
            parts: [
              { text: prompt },
              { inline_data: { mime_type: content_type, data: Base64.strict_encode64(image_bytes) } }
            ]
          } ],
          generationConfig: {
            responseMimeType: "application/json",
            responseSchema: Provider.result_schema,
            temperature: 0.1
          }
        }
      )

      text = response.dig("candidates", 0, "content", "parts", 0, "text")
      raise InvalidResponse, "Gemini returned no hold map." if text.blank?

      JSON.parse(text)
    rescue JSON::ParserError
      raise InvalidResponse, "Gemini returned invalid hold-map JSON."
    end
  end
end
