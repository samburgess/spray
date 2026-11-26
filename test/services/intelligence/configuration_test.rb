require "test_helper"

class Intelligence::ConfigurationTest < ActiveSupport::TestCase
  test "defaults to OpenAI and the current configured model" do
    with_environment(
      "INTELLIGENCE_PROVIDER" => nil,
      "INTELLIGENCE_MODEL" => nil
    ) do
      assert_equal "openai", Intelligence::Configuration.provider_name
      assert_equal "gpt-6.2-astra", Intelligence::Configuration.model_name
    end
  end

  test "allows provider and model changes without code changes" do
    with_environment(
      "INTELLIGENCE_PROVIDER" => "gemini",
      "INTELLIGENCE_MODEL" => "next-vision-model"
    ) do
      assert_equal "gemini", Intelligence::Configuration.provider_name
      assert_equal "next-vision-model", Intelligence::Configuration.model_name
    end
  end

  test "reports whether credentials are configured" do
    with_environment("OPENAI_API_KEY" => "") do
      assert_not Intelligence::Configuration.credentials_configured?(provider: "openai")
    end

    with_environment("OPENAI_API_KEY" => "test-key") do
      assert Intelligence::Configuration.credentials_configured?(provider: "openai")
    end
  end

  private

  def with_environment(changes)
    previous = changes.to_h { |name,| [ name, ENV[name] ] }
    changes.each { |name, value| value.nil? ? ENV.delete(name) : ENV[name] = value }
    yield
  ensure
    previous.each { |name, value| value.nil? ? ENV.delete(name) : ENV[name] = value }
  end
end
