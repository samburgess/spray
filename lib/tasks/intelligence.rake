namespace :intelligence do
  desc "Verify the configured intelligence provider, credentials, and model availability"
  task check: :environment do
    provider_name = Intelligence::Configuration.provider_name
    model_name = Intelligence::Configuration.model_name(provider: provider_name)

    puts "Provider: #{provider_name}"
    puts "Model: #{model_name}"

    unless Intelligence::Configuration.credentials_configured?(provider: provider_name)
      abort "Missing credentials for #{provider_name}. Configure the provider API key and retry."
    end

    provider = Intelligence::Provider.build
    if provider.respond_to?(:check_model!)
      provider.check_model!
      puts "Model check: available"
    else
      puts "Model check: credentials configured; this provider has no remote preflight check."
    end
  rescue Intelligence::InvalidResponse => error
    abort "Model check failed: #{error.message}"
  end
end
