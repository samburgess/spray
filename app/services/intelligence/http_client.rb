require "net/http"

module Intelligence
  class HttpClient
    TIMEOUT = 180

    def self.get_json(url, headers:)
      uri = URI(url)
      request = Net::HTTP::Get.new(uri)
      headers.each { |key, value| request[key] = value }
      perform(uri, request)
    end

    def self.post_json(url, headers:, body:)
      uri = URI(url)
      request = Net::HTTP::Post.new(uri)
      headers.each { |key, value| request[key] = value }
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(body)

      perform(uri, request)
    end

    def self.perform(uri, request)
      response = Net::HTTP.start(
        uri.hostname,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: 15,
        read_timeout: TIMEOUT,
        write_timeout: TIMEOUT
      ) { |http| http.request(request) }

      parsed = JSON.parse(response.body)
      return parsed if response.is_a?(Net::HTTPSuccess)

      message = parsed.dig("error", "message") || "Provider request failed with HTTP #{response.code}."
      raise InvalidResponse, message
    rescue JSON::ParserError
      raise InvalidResponse, "The provider returned an unreadable response."
    end

    private_class_method :perform
  end
end
