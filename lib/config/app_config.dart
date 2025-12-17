import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// App configuration and environment management
class AppConfig {
  static late AppConfig _instance;
  static AppConfig get instance => _instance;

  // App Information
  late final String appName;
  late final String packageName;
  late final String version;
  late final String buildNumber;

  // Environment
  late final AppEnvironment environment;
  late final bool isProduction;
  late final bool isDevelopment;

  // Device Information
  late final DeviceInfo deviceInfo;

  // Feature Flags
  late final Map<String, bool> featureFlags;

  // API Configuration
  late final String baseUrl;
  late final String apiKey;
  late final Duration requestTimeout;

  // Cache Configuration
  late final Duration cacheTimeout;
  late final int maxCacheSize;

  // Performance Configuration
  late final bool enablePerformanceMonitoring;
  late final bool enableErrorReporting;
  late final bool enableAnalytics;

  AppConfig._();

  /// Initialize app configuration
  static Future<void> initialize({
    AppEnvironment environment = AppEnvironment.development,
    Map<String, bool>? featureFlags,
  }) async {
    _instance = AppConfig._();

    // Get package info
    final packageInfo = await PackageInfo.fromPlatform();
    _instance.appName = packageInfo.appName;
    _instance.packageName = packageInfo.packageName;
    _instance.version = packageInfo.version;
    _instance.buildNumber = packageInfo.buildNumber;

    // Set environment
    _instance.environment = environment;
    _instance.isProduction = environment == AppEnvironment.production;
    _instance.isDevelopment = environment == AppEnvironment.development;

    // Get device info
    _instance.deviceInfo = await _getDeviceInfo();

    // Configure based on environment
    _configureForEnvironment(environment);

    // Set feature flags
    _instance.featureFlags = featureFlags ?? _getDefaultFeatureFlags();

    if (kDebugMode) {
      debugPrint('App Configuration Initialized:');
      debugPrint('  Name: ${_instance.appName}');
      debugPrint('  Version: ${_instance.version}');
      debugPrint('  Environment: ${_instance.environment}');
      debugPrint('  Device: ${_instance.deviceInfo}');
    }
  }

  /// Configure settings based on environment
  static void _configureForEnvironment(AppEnvironment environment) {
    switch (environment) {
      case AppEnvironment.development:
        _instance.baseUrl = 'http://192.168.0.107:8000';
        _instance.apiKey = 'dev_api_key_123';
        _instance.requestTimeout = const Duration(seconds: 30);
        _instance.cacheTimeout = const Duration(minutes: 5);
        _instance.maxCacheSize = 50 * 1024 * 1024; // 50MB
        _instance.enablePerformanceMonitoring = true;
        _instance.enableErrorReporting = true;
        _instance.enableAnalytics = false;
        break;

      case AppEnvironment.staging:
        _instance.baseUrl = 'https://api-staging.foodtracker.com';
        _instance.apiKey = 'staging_api_key_456';
        _instance.requestTimeout = const Duration(seconds: 20);
        _instance.cacheTimeout = const Duration(minutes: 10);
        _instance.maxCacheSize = 100 * 1024 * 1024; // 100MB
        _instance.enablePerformanceMonitoring = true;
        _instance.enableErrorReporting = true;
        _instance.enableAnalytics = true;
        break;

      case AppEnvironment.production:
        _instance.baseUrl = 'https://api.foodtracker.com';
        _instance.apiKey = 'prod_api_key_789';
        _instance.requestTimeout = const Duration(seconds: 15);
        _instance.cacheTimeout = const Duration(hours: 1);
        _instance.maxCacheSize = 200 * 1024 * 1024; // 200MB
        _instance.enablePerformanceMonitoring = false;
        _instance.enableErrorReporting = true;
        _instance.enableAnalytics = true;
        break;
    }
  }

  /// Get device information
  static Future<DeviceInfo> _getDeviceInfo() async {
    final deviceInfoPlugin = DeviceInfoPlugin();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidInfo = await deviceInfoPlugin.androidInfo;
      return DeviceInfo(
        platform: 'Android',
        model: androidInfo.model,
        version: androidInfo.version.release,
        manufacturer: androidInfo.manufacturer,
        isPhysicalDevice: androidInfo.isPhysicalDevice,
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosInfo = await deviceInfoPlugin.iosInfo;
      return DeviceInfo(
        platform: 'iOS',
        model: iosInfo.model,
        version: iosInfo.systemVersion,
        manufacturer: 'Apple',
        isPhysicalDevice: iosInfo.isPhysicalDevice,
      );
    } else {
      return DeviceInfo(
        platform: 'Unknown',
        model: 'Unknown',
        version: 'Unknown',
        manufacturer: 'Unknown',
        isPhysicalDevice: true,
      );
    }
  }

  /// Get default feature flags
  static Map<String, bool> _getDefaultFeatureFlags() {
    return {
      'camera_enabled': true,
      'barcode_scanning': true,
      'voice_input': false,
      'social_sharing': true,
      'premium_features': false,
      'offline_mode': true,
      'dark_theme': true,
      'analytics': true,
      'push_notifications': true,
      'biometric_auth': true,
    };
  }

  /// Check if feature is enabled
  bool isFeatureEnabled(String featureName) {
    return featureFlags[featureName] ?? false;
  }

  /// Update feature flag
  void setFeatureFlag(String featureName, bool enabled) {
    featureFlags[featureName] = enabled;
  }

  /// Get app display name
  String get displayName => appName;

  /// Get full version string
  String get fullVersion => '$version+$buildNumber';

  /// Check if running on tablet
  bool get isTablet {
    // This is a simple heuristic; you might want to use a more sophisticated method
    return false; // Implement based on screen size or device type
  }

  /// Get environment-specific configuration
  T getConfigValue<T>(String key, T defaultValue) {
    // Implement configuration value retrieval based on environment
    // This could read from environment variables, config files, etc.
    return defaultValue;
  }
}

/// App environment enumeration
enum AppEnvironment {
  development,
  staging,
  production,
}

/// Device information class
class DeviceInfo {
  final String platform;
  final String model;
  final String version;
  final String manufacturer;
  final bool isPhysicalDevice;

  DeviceInfo({
    required this.platform,
    required this.model,
    required this.version,
    required this.manufacturer,
    required this.isPhysicalDevice,
  });

  @override
  String toString() {
    return '$manufacturer $model ($platform $version)';
  }

  Map<String, dynamic> toMap() {
    return {
      'platform': platform,
      'model': model,
      'version': version,
      'manufacturer': manufacturer,
      'isPhysicalDevice': isPhysicalDevice,
    };
  }
}

/// Build configuration for different build types
class BuildConfig {
  static const String buildType = String.fromEnvironment(
    'BUILD_TYPE',
    defaultValue: 'debug',
  );

  static const bool isDebug = buildType == 'debug';
  static const bool isRelease = buildType == 'release';
  static const bool isProfile = buildType == 'profile';

  // API Configuration from environment
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-dev.foodtracker.com',
  );

  static const String apiKey = String.fromEnvironment(
    'API_KEY',
    defaultValue: 'dev_api_key',
  );

  // Feature flags from environment
  static const bool enableCrashReporting = bool.fromEnvironment(
    'ENABLE_CRASH_REPORTING',
    defaultValue: false,
  );

  static const bool enableAnalytics = bool.fromEnvironment(
    'ENABLE_ANALYTICS',
    defaultValue: false,
  );

  static const bool enablePerformanceMonitoring = bool.fromEnvironment(
    'ENABLE_PERFORMANCE_MONITORING',
    defaultValue: true,
  );

  // App Store Configuration
  static const String appStoreId = String.fromEnvironment(
    'APP_STORE_ID',
    defaultValue: '',
  );

  static const String playStoreId = String.fromEnvironment(
    'PLAY_STORE_ID',
    defaultValue: 'com.example.foodtracker',
  );
}

/// App constants
class AppConstants {
  // App Information
  static const String appName = 'Food Tracker';
  static const String appDescription = 'Your personal nutrition companion';
  static const String appVersion = '1.0.0';

  // URLs
  static const String privacyPolicyUrl = 'https://foodtracker.com/privacy';
  static const String termsOfServiceUrl = 'https://foodtracker.com/terms';
  static const String supportUrl = 'https://foodtracker.com/support';
  static const String feedbackUrl = 'https://foodtracker.com/feedback';

  // Database
  static const String databaseName = 'food_tracker.db';
  static const int databaseVersion = 1;

  // Storage Keys
  static const String userPrefsKey = 'user_preferences';
  static const String onboardingKey = 'onboarding_completed';
  static const String themeKey = 'theme_mode';
  static const String languageKey = 'language_code';

  // API Endpoints
  static const String authEndpoint = '/auth';
  static const String userEndpoint = '/user';
  static const String foodEndpoint = '/food';
  static const String nutritionEndpoint = '/nutrition';

  // Cache Keys
  static const String userCacheKey = 'user_cache';
  static const String foodCacheKey = 'food_cache';
  static const String nutritionCacheKey = 'nutrition_cache';

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration cacheTimeout = Duration(hours: 24);
  static const Duration syncInterval = Duration(minutes: 15);

  // Limits
  static const int maxFoodItemsPerDay = 50;
  static const int maxImageSizeMB = 10;
  static const int maxCacheSizeMB = 100;

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 8.0;
  static const double defaultElevation = 2.0;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration longAnimation = Duration(milliseconds: 500);
}
