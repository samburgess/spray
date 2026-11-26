module Intelligence
  class Configuration
    DEFAULT_PROVIDER = "openai"
    DEFAULT_MODELS = {
      "openai" => "gpt-6.2-astra",
      "gemini" => "gemini-2.5-flash",
      "mock" => "local-demo"
    }.freeze
    DEFAULT_REASONING_EFFORT = "high"

    class << self
      def provider_name
        ENV["INTELLIGENCE_PROVIDER"].presence&.downcase || DEFAULT_PROVIDER
      end

      def model_name(provider: provider_name)
        ENV["INTELLIGENCE_MODEL"].presence || DEFAULT_MODELS.fetch(provider)
      end

      def reasoning_effort
        ENV["INTELLIGENCE_REASONING_EFFORT"].presence || DEFAULT_REASONING_EFFORT
      end

      def credentials_configured?(provider: provider_name)
        case provider
        when "openai" then ENV["OPENAI_API_KEY"].present?
        when "gemini" then ENV["GEMINI_API_KEY"].present?
        when "mock" then true
        else false
        end
      end
    end
  end
end
