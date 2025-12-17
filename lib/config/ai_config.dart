/// Configuration for AI Diet Plan Service
///
/// SECURITY WARNING (DEV ONLY):
/// - These values are currently hard-coded for local development.
/// - For production, move keys/endpoints to secure storage or env vars.
library;

class AIConfig {
  // Azure OpenAI Configuration for diet plan generation
  //
  // Target URL provided:
  // https://eastus2.api.cognitive.microsoft.com/openai/deployments/gpt-4.1-mini/chat/completions?api-version=2025-01-01-preview
  static const String azureDietPlanEndpoint =
      'https://eastus2.api.cognitive.microsoft.com/openai/deployments/gpt-4.1-mini/chat/completions?api-version=2025-01-01-preview';

  /// Azure API key (provided by user for this deployment).
  static const String azureApiKey = 'bb341f839e0f4832b4d9555f3ce02fab';

  /// Max tokens for diet-plan responses.
  static const int maxTokens = 3000;

  /// Temperature (creativity) - 0.0 (precise) to 1.0 (creative)
  static const double temperature = 0.7;

  /// Timeout duration for API calls
  static const Duration apiTimeout = Duration(seconds: 60);

  /// Get the configured API key
  static String getApiKey() {
    return azureApiKey;
  }

  /// Validate that API keys are configured
  static bool isConfigured() {
    return azureApiKey.isNotEmpty && azureDietPlanEndpoint.isNotEmpty;
  }

  /// Get configuration status message
  static String getStatusMessage() {
    if (!isConfigured()) {
      return 'API key not configured. Please add your Azure OpenAI API key to AIConfig.';
    }
    return 'AI configuration OK. Using Azure OpenAI for diet plans.';
  }
}
