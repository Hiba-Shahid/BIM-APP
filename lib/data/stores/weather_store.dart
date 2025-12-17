import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_models.dart';
import '../storage/base_storage.dart';

/// Storage for weather data with caching and location management
class WeatherStore {
  static const String _weatherDataKey = 'weather_data_';
  static const String _locationsKey = 'weather_locations';
  static const String _preferencesKey = 'weather_preferences_';
  static const String _alertsKey = 'weather_alerts_';
  static const String _defaultLocationKey = 'default_location';
  static const String _lastUpdateKey = 'weather_last_update';
  
  late SharedPreferences _prefs;
  final Map<String, CacheItem<WeatherData>> _cache = {};

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Save weather data with automatic caching
  Future<StorageResult<void>> saveWeatherData(WeatherData weather) async {
    try {
      final key = _weatherDataKey + weather.locationId;
      final json = jsonEncode(weather.toJson());
      
      await _prefs.setString(key, json);
      await _prefs.setString(_lastUpdateKey, DateTime.now().toIso8601String());
      
      // Cache the data
      const cacheTime = Duration(minutes: 30);
      _cache[weather.locationId] = CacheItem(
        data: weather,
        ttl: cacheTime,
      );
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save weather data: $e');
    }
  }

  /// Get weather data with cache support
  Future<StorageResult<WeatherData?>> getWeatherData(String locationId) async {
    try {
      // Check cache first
      final cachedItem = _cache[locationId];
      if (cachedItem != null && !cachedItem.isExpired) {
        return StorageResult.success(cachedItem.data);
      }
      
      // Load from storage
      final key = _weatherDataKey + locationId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final weather = WeatherData.fromJson(data);
      
      // Check if data is still valid
      if (weather.isExpired || weather.isStale) {
        // Return stale data but indicate it needs refresh
        return StorageResult.success(weather);
      }
      
      // Cache the data
      const cacheTime = Duration(minutes: 30);
      _cache[locationId] = CacheItem(
        data: weather,
        ttl: cacheTime,
      );
      
      return StorageResult.success(weather);
    } catch (e) {
      return StorageResult.failure('Failed to get weather data: $e');
    }
  }

  /// Get weather data for current location
  Future<StorageResult<WeatherData?>> getCurrentWeatherData() async {
    try {
      final defaultLocationId = await getDefaultLocationId();
      if (defaultLocationId == null) {
        return StorageResult.success(null);
      }
      
      return await getWeatherData(defaultLocationId);
    } catch (e) {
      return StorageResult.failure('Failed to get current weather data: $e');
    }
  }

  /// Save weather location
  Future<StorageResult<void>> saveLocation(WeatherLocation location) async {
    try {
      final locationsResult = await getLocations();
      
      List<WeatherLocation> locations;
      if (locationsResult.isSuccess && locationsResult.data != null) {
        locations = List.from(locationsResult.data!);
        
        // Update existing location or add new one
        final existingIndex = locations.indexWhere((l) => l.id == location.id);
        if (existingIndex != -1) {
          locations[existingIndex] = location;
        } else {
          locations.add(location);
        }
      } else {
        locations = [location];
      }
      
      // If this is the first location or marked as default, set it as default
      if (location.isDefault || locations.length == 1) {
        await setDefaultLocation(location.id);
        
        // Update all other locations to not be default
        locations = locations.map((l) => l.id == location.id 
            ? l.copyWith(isDefault: true)
            : l.copyWith(isDefault: false)
        ).toList();
      }
      
      final json = jsonEncode(locations.map((l) => l.toJson()).toList());
      await _prefs.setString(_locationsKey, json);
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save location: $e');
    }
  }

  /// Get all saved locations
  Future<StorageResult<List<WeatherLocation>?>> getLocations() async {
    try {
      final json = _prefs.getString(_locationsKey);
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json) as List;
      final locations = data.map((item) => WeatherLocation.fromJson(item)).toList();
      
      return StorageResult.success(locations);
    } catch (e) {
      return StorageResult.failure('Failed to get locations: $e');
    }
  }

  /// Get location by ID
  Future<StorageResult<WeatherLocation?>> getLocation(String locationId) async {
    try {
      final locationsResult = await getLocations();
      if (!locationsResult.isSuccess || locationsResult.data == null) {
        return StorageResult.success(null);
      }
      
      final location = locationsResult.data!
          .where((l) => l.id == locationId)
          .firstOrNull;
      
      return StorageResult.success(location);
    } catch (e) {
      return StorageResult.failure('Failed to get location: $e');
    }
  }

  /// Delete location
  Future<StorageResult<void>> deleteLocation(String locationId) async {
    try {
      final locationsResult = await getLocations();
      if (!locationsResult.isSuccess || locationsResult.data == null) {
        return StorageResult.success(null);
      }
      
      final locations = locationsResult.data!
          .where((l) => l.id != locationId)
          .toList();
      
      // If deleted location was default, set first remaining as default
      final deletedLocation = locationsResult.data!
          .where((l) => l.id == locationId)
          .firstOrNull;
      
      if (deletedLocation?.isDefault == true && locations.isNotEmpty) {
        locations.first = locations.first.copyWith(isDefault: true);
        await setDefaultLocation(locations.first.id);
      } else if (locations.isEmpty) {
        await _prefs.remove(_defaultLocationKey);
      }
      
      final json = jsonEncode(locations.map((l) => l.toJson()).toList());
      await _prefs.setString(_locationsKey, json);
      
      // Remove cached weather data for this location
      _cache.remove(locationId);
      await _prefs.remove(_weatherDataKey + locationId);
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to delete location: $e');
    }
  }

  /// Set default location
  Future<StorageResult<void>> setDefaultLocation(String locationId) async {
    try {
      await _prefs.setString(_defaultLocationKey, locationId);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to set default location: $e');
    }
  }

  /// Get default location ID
  Future<String?> getDefaultLocationId() async {
    return _prefs.getString(_defaultLocationKey);
  }

  /// Get default location
  Future<StorageResult<WeatherLocation?>> getDefaultLocation() async {
    try {
      final locationId = await getDefaultLocationId();
      if (locationId == null) {
        return StorageResult.success(null);
      }
      
      return await getLocation(locationId);
    } catch (e) {
      return StorageResult.failure('Failed to get default location: $e');
    }
  }

  /// Save weather preferences
  Future<StorageResult<void>> savePreferences(WeatherPreferences preferences) async {
    try {
      final key = _preferencesKey + preferences.userId;
      final json = jsonEncode(preferences.toJson());
      await _prefs.setString(key, json);
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save weather preferences: $e');
    }
  }

  /// Get weather preferences
  Future<StorageResult<WeatherPreferences?>> getPreferences(String userId) async {
    try {
      final key = _preferencesKey + userId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final preferences = WeatherPreferences.fromJson(data);
      
      return StorageResult.success(preferences);
    } catch (e) {
      return StorageResult.failure('Failed to get weather preferences: $e');
    }
  }

  /// Update weather preference
  Future<StorageResult<WeatherPreferences>> updatePreference(
    String userId, 
    String key, 
    dynamic value
  ) async {
    try {
      final preferencesResult = await getPreferences(userId);
      
      WeatherPreferences preferences;
      if (preferencesResult.data == null) {
        preferences = WeatherPreferences(userId: userId);
      } else {
        preferences = preferencesResult.data!;
      }
      
      // Update specific preference
      switch (key) {
        case 'temperatureUnit':
          preferences = preferences.copyWith(
            temperatureUnit: TemperatureUnit.values.byName(value),
          );
          break;
        case 'windSpeedUnit':
          preferences = preferences.copyWith(
            windSpeedUnit: WindSpeedUnit.values.byName(value),
          );
          break;
        case 'showHourlyForecast':
          preferences = preferences.copyWith(showHourlyForecast: value);
          break;
        case 'enableWeatherAlerts':
          preferences = preferences.copyWith(enableWeatherAlerts: value);
          break;
        // Add more cases as needed
      }
      
      await savePreferences(preferences);
      return StorageResult.success(preferences);
    } catch (e) {
      return StorageResult.failure('Failed to update preference: $e');
    }
  }

  /// Save weather alerts
  Future<StorageResult<void>> saveAlerts(List<WeatherAlert> alerts) async {
    try {
      final json = jsonEncode(alerts.map((alert) => alert.toJson()).toList());
      await _prefs.setString(_alertsKey, json);
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save weather alerts: $e');
    }
  }

  /// Get weather alerts
  Future<StorageResult<List<WeatherAlert>>> getAlerts({bool activeOnly = false}) async {
    try {
      final json = _prefs.getString(_alertsKey);
      if (json == null) {
        return StorageResult.success([]);
      }
      
      final data = jsonDecode(json) as List;
      var alerts = data.map((item) => WeatherAlert.fromJson(item)).toList();
      
      if (activeOnly) {
        alerts = alerts.where((alert) => alert.isActive).toList();
      }
      
      return StorageResult.success(alerts);
    } catch (e) {
      return StorageResult.failure('Failed to get weather alerts: $e');
    }
  }

  /// Add weather alert
  Future<StorageResult<void>> addAlert(WeatherAlert alert) async {
    try {
      final alertsResult = await getAlerts();
      if (!alertsResult.isSuccess) {
        return StorageResult.failure(alertsResult.error!);
      }
      
      final alerts = alertsResult.data!;
      
      // Remove existing alert with same ID if exists
      alerts.removeWhere((a) => a.id == alert.id);
      
      // Add new alert
      alerts.add(alert);
      
      return await saveAlerts(alerts);
    } catch (e) {
      return StorageResult.failure('Failed to add weather alert: $e');
    }
  }

  /// Remove weather alert
  Future<StorageResult<void>> removeAlert(String alertId) async {
    try {
      final alertsResult = await getAlerts();
      if (!alertsResult.isSuccess) {
        return StorageResult.failure(alertsResult.error!);
      }
      
      final alerts = alertsResult.data!;
      alerts.removeWhere((a) => a.id == alertId);
      
      return await saveAlerts(alerts);
    } catch (e) {
      return StorageResult.failure('Failed to remove weather alert: $e');
    }
  }

  /// Clear expired weather data
  Future<StorageResult<void>> clearExpiredData() async {
    try {
      final keys = _prefs.getKeys()
          .where((key) => key.startsWith(_weatherDataKey))
          .toList();
      
      for (final key in keys) {
        final json = _prefs.getString(key);
        if (json != null) {
          try {
            final data = jsonDecode(json);
            final weather = WeatherData.fromJson(data);
            
            if (weather.isExpired) {
              await _prefs.remove(key);
              final locationId = key.substring(_weatherDataKey.length);
              _cache.remove(locationId);
            }
          } catch (e) {
            // Remove corrupted data
            await _prefs.remove(key);
          }
        }
      }
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear expired data: $e');
    }
  }

  /// Clear all weather data
  Future<StorageResult<void>> clearAll() async {
    try {
      final keys = _prefs.getKeys().where((key) =>
          key.startsWith(_weatherDataKey) ||
          key == _locationsKey ||
          key.startsWith(_preferencesKey) ||
          key == _alertsKey ||
          key == _defaultLocationKey ||
          key == _lastUpdateKey
      ).toList();
      
      for (final key in keys) {
        await _prefs.remove(key);
      }
      
      _cache.clear();
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear weather store: $e');
    }
  }

  /// Check if location has cached data
  bool hasCachedData(String locationId) {
    final cachedItem = _cache[locationId];
    return cachedItem != null && !cachedItem.isExpired;
  }

  /// Get last update time
  Future<DateTime?> getLastUpdateTime() async {
    final timestamp = _prefs.getString(_lastUpdateKey);
    if (timestamp == null) return null;
    return DateTime.parse(timestamp);
  }

  /// Check if data needs refresh
  Future<bool> needsRefresh(String locationId) async {
    try {
      final weatherResult = await getWeatherData(locationId);
      if (!weatherResult.isSuccess || weatherResult.data == null) {
        return true;
      }
      
      final weather = weatherResult.data!;
      return weather.isExpired || weather.isStale;
    } catch (e) {
      return true;
    }
  }

  /// Get weather statistics
  Future<StorageResult<Map<String, dynamic>>> getWeatherStatistics() async {
    try {
      final locations = await getLocations();
      final lastUpdate = await getLastUpdateTime();
      final activeAlerts = await getAlerts(activeOnly: true);
      
      final stats = {
        'totalLocations': locations.data?.length ?? 0,
        'lastUpdateTime': lastUpdate?.toIso8601String(),
        'activeAlertsCount': activeAlerts.data?.length ?? 0,
        'cacheSize': _cache.length,
        'expiredCacheItems': _cache.values.where((item) => item.isExpired).length,
      };
      
      return StorageResult.success(stats);
    } catch (e) {
      return StorageResult.failure('Failed to get weather statistics: $e');
    }
  }

  /// Convert temperature based on user preference
  double convertTemperature(double celsius, TemperatureUnit unit) {
    switch (unit) {
      case TemperatureUnit.celsius:
        return celsius;
      case TemperatureUnit.fahrenheit:
        return (celsius * 9/5) + 32;
      case TemperatureUnit.kelvin:
        return celsius + 273.15;
    }
  }

  /// Convert wind speed based on user preference
  double convertWindSpeed(double ms, WindSpeedUnit unit) {
    switch (unit) {
      case WindSpeedUnit.ms:
        return ms;
      case WindSpeedUnit.kmh:
        return ms * 3.6;
      case WindSpeedUnit.mph:
        return ms * 2.237;
      case WindSpeedUnit.knots:
        return ms * 1.944;
    }
  }
}