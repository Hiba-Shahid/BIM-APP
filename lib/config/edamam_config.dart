/// Configuration for Edamam Food Image / Vision API
///
/// SECURITY WARNING:
/// - Do NOT commit your real credentials to version control.
/// - These fields are placeholders – replace them via a secure mechanism
///   (e.g. build-time env, secrets manager) before releasing.
library;

class EdamamConfig {
  /// Your Edamam Application ID (from the Edamam dashboard).
  static const String appId = '07d50733';

  /// Your Edamam Application Key (from the Edamam dashboard).
  static const String appKey = '80fcb49b500737827a9a23f7049653b9';

  /// Vision endpoint used to detect foods from an image.
  ///
  /// See: Food Database / Vision API docs.
  static const String visionEndpoint =
      'https://api.edamam.com/api/food-database/nutrients-from-image';

  /// Returns true if both appId and appKey are non-empty.
  ///
  /// We no longer compare against specific values, since in your app
  /// you are providing real credentials directly in this file.
  static bool get isConfigured => appId.isNotEmpty && appKey.isNotEmpty;
}


