import 'package:shared_preferences/shared_preferences.dart';

/// Helper class for managing SharedPreferences throughout the app
class PreferencesHelper {
  static const String _firstTimeUserKey = 'is_first_time_user';
  static const String _onboardingCompletedKey = 'onboarding_completed';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _themePreferenceKey = 'theme_preference';
  static const String _notificationsEnabledKey = 'notifications_enabled';

  static SharedPreferences? _prefs;

  /// Initialize SharedPreferences
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Get SharedPreferences instance
  static SharedPreferences get prefs {
    if (_prefs == null) {
      throw Exception('PreferencesHelper not initialized. Call PreferencesHelper.init() first.');
    }
    return _prefs!;
  }

  // First-time user management
  /// Check if this is the user's first time opening the app
  static Future<bool> isFirstTimeUser() async {
    await init();
    return prefs.getBool(_firstTimeUserKey) ?? true;
  }

  /// Mark that the user has completed the welcome screen
  static Future<void> setFirstTimeUserComplete() async {
    await init();
    await prefs.setBool(_firstTimeUserKey, false);
  }

  /// Reset first-time user flag (useful for testing)
  static Future<void> resetFirstTimeUser() async {
    await init();
    await prefs.setBool(_firstTimeUserKey, true);
  }

  // Onboarding management
  /// Check if user has completed the full onboarding process
  static Future<bool> isOnboardingCompleted() async {
    await init();
    return prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  /// Mark onboarding as completed
  static Future<void> setOnboardingCompleted() async {
    await init();
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  /// Reset onboarding status (useful for testing)
  static Future<void> resetOnboarding() async {
    await init();
    await prefs.setBool(_onboardingCompletedKey, false);
  }

  // User information
  /// Save user ID
  static Future<void> setUserId(String userId) async {
    await init();
    await prefs.setString(_userIdKey, userId);
  }

  /// Get stored user ID
  static Future<String?> getUserId() async {
    await init();
    return prefs.getString(_userIdKey);
  }

  /// Save user name
  static Future<void> setUserName(String userName) async {
    await init();
    await prefs.setString(_userNameKey, userName);
  }

  /// Get stored user name
  static Future<String?> getUserName() async {
    await init();
    return prefs.getString(_userNameKey);
  }

  // App preferences
  /// Set theme preference (light/dark/system)
  static Future<void> setThemePreference(String theme) async {
    await init();
    await prefs.setString(_themePreferenceKey, theme);
  }

  /// Get theme preference
  static Future<String> getThemePreference() async {
    await init();
    return prefs.getString(_themePreferenceKey) ?? 'system';
  }

  /// Set notifications enabled
  static Future<void> setNotificationsEnabled(bool enabled) async {
    await init();
    await prefs.setBool(_notificationsEnabledKey, enabled);
  }

  /// Get notifications enabled status
  static Future<bool> areNotificationsEnabled() async {
    await init();
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  // Utility methods
  /// Clear all preferences (useful for logout or reset)
  static Future<void> clearAll() async {
    await init();
    await prefs.clear();
  }

  /// Clear specific preference
  static Future<void> remove(String key) async {
    await init();
    await prefs.remove(key);
  }

  /// Check if a key exists
  static Future<bool> containsKey(String key) async {
    await init();
    return prefs.containsKey(key);
  }

  /// Get all keys
  static Future<Set<String>> getAllKeys() async {
    await init();
    return prefs.getKeys();
  }

  /// Save custom string value
  static Future<void> setString(String key, String value) async {
    await init();
    await prefs.setString(key, value);
  }

  /// Get custom string value
  static Future<String?> getString(String key) async {
    await init();
    return prefs.getString(key);
  }

  /// Save custom boolean value
  static Future<void> setBool(String key, bool value) async {
    await init();
    await prefs.setBool(key, value);
  }

  /// Get custom boolean value
  static Future<bool?> getBool(String key) async {
    await init();
    return prefs.getBool(key);
  }

  /// Save custom integer value
  static Future<void> setInt(String key, int value) async {
    await init();
    await prefs.setInt(key, value);
  }

  /// Get custom integer value
  static Future<int?> getInt(String key) async {
    await init();
    return prefs.getInt(key);
  }

  /// Save custom double value
  static Future<void> setDouble(String key, double value) async {
    await init();
    await prefs.setDouble(key, value);
  }

  /// Get custom double value
  static Future<double?> getDouble(String key) async {
    await init();
    return prefs.getDouble(key);
  }

  /// Save custom string list
  static Future<void> setStringList(String key, List<String> value) async {
    await init();
    await prefs.setStringList(key, value);
  }

  /// Get custom string list
  static Future<List<String>?> getStringList(String key) async {
    await init();
    return prefs.getStringList(key);
  }
}