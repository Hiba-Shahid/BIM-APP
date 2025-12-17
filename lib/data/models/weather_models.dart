/// Weather data models for location-based weather information
class WeatherData {
  final String id;
  final String locationId;
  final String locationName;
  final double latitude;
  final double longitude;
  final CurrentWeather current;
  final List<WeatherForecast>? forecast;
  final DateTime timestamp;
  final DateTime? expiresAt;
  final Map<String, dynamic>? metadata;

  WeatherData({
    required this.id,
    required this.locationId,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.current,
    this.forecast,
    DateTime? timestamp,
    this.expiresAt,
    this.metadata,
  }) : timestamp = timestamp ?? DateTime.now();

  WeatherData copyWith({
    String? id,
    String? locationId,
    String? locationName,
    double? latitude,
    double? longitude,
    CurrentWeather? current,
    List<WeatherForecast>? forecast,
    DateTime? timestamp,
    DateTime? expiresAt,
    Map<String, dynamic>? metadata,
  }) {
    return WeatherData(
      id: id ?? this.id,
      locationId: locationId ?? this.locationId,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      current: current ?? this.current,
      forecast: forecast ?? this.forecast,
      timestamp: timestamp ?? this.timestamp,
      expiresAt: expiresAt ?? this.expiresAt,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'locationId': locationId,
      'locationName': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'current': current.toJson(),
      'forecast': forecast?.map((f) => f.toJson()).toList(),
      'timestamp': timestamp.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'metadata': metadata,
    };
  }

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    return WeatherData(
      id: json['id'],
      locationId: json['locationId'],
      locationName: json['locationName'],
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
      current: CurrentWeather.fromJson(json['current']),
      forecast: (json['forecast'] as List?)
          ?.map((f) => WeatherForecast.fromJson(f))
          .toList(),
      timestamp: DateTime.parse(json['timestamp']),
      expiresAt:
          json['expiresAt'] != null ? DateTime.parse(json['expiresAt']) : null,
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  bool get isStale {
    // Consider data stale after 30 minutes for current weather
    final staleThreshold = timestamp.add(const Duration(minutes: 30));
    return DateTime.now().isAfter(staleThreshold);
  }
}

/// Current weather conditions
class CurrentWeather {
  final double temperature; // in Celsius
  final double feelsLike; // in Celsius
  final int humidity; // percentage
  final double pressure; // in hPa
  final double? windSpeed; // in m/s
  final int? windDirection; // in degrees
  final double? visibility; // in km
  final double? uvIndex;
  final WeatherCondition condition;
  final String description;
  final String? iconCode;
  final DateTime observationTime;
  final AirQuality? airQuality;

  CurrentWeather({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.pressure,
    this.windSpeed,
    this.windDirection,
    this.visibility,
    this.uvIndex,
    required this.condition,
    required this.description,
    this.iconCode,
    DateTime? observationTime,
    this.airQuality,
  }) : observationTime = observationTime ?? DateTime.now();

  CurrentWeather copyWith({
    double? temperature,
    double? feelsLike,
    int? humidity,
    double? pressure,
    double? windSpeed,
    int? windDirection,
    double? visibility,
    double? uvIndex,
    WeatherCondition? condition,
    String? description,
    String? iconCode,
    DateTime? observationTime,
    AirQuality? airQuality,
  }) {
    return CurrentWeather(
      temperature: temperature ?? this.temperature,
      feelsLike: feelsLike ?? this.feelsLike,
      humidity: humidity ?? this.humidity,
      pressure: pressure ?? this.pressure,
      windSpeed: windSpeed ?? this.windSpeed,
      windDirection: windDirection ?? this.windDirection,
      visibility: visibility ?? this.visibility,
      uvIndex: uvIndex ?? this.uvIndex,
      condition: condition ?? this.condition,
      description: description ?? this.description,
      iconCode: iconCode ?? this.iconCode,
      observationTime: observationTime ?? this.observationTime,
      airQuality: airQuality ?? this.airQuality,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'temperature': temperature,
      'feelsLike': feelsLike,
      'humidity': humidity,
      'pressure': pressure,
      'windSpeed': windSpeed,
      'windDirection': windDirection,
      'visibility': visibility,
      'uvIndex': uvIndex,
      'condition': condition.name,
      'description': description,
      'iconCode': iconCode,
      'observationTime': observationTime.toIso8601String(),
      'airQuality': airQuality?.toJson(),
    };
  }

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: json['temperature'].toDouble(),
      feelsLike: json['feelsLike'].toDouble(),
      humidity: json['humidity'],
      pressure: json['pressure'].toDouble(),
      windSpeed: json['windSpeed']?.toDouble(),
      windDirection: json['windDirection'],
      visibility: json['visibility']?.toDouble(),
      uvIndex: json['uvIndex']?.toDouble(),
      condition: WeatherCondition.values.byName(json['condition']),
      description: json['description'],
      iconCode: json['iconCode'],
      observationTime: DateTime.parse(json['observationTime']),
      airQuality: json['airQuality'] != null
          ? AirQuality.fromJson(json['airQuality'])
          : null,
    );
  }
}

/// Weather forecast for a specific time
class WeatherForecast {
  final String id;
  final DateTime forecastTime;
  final double temperature;
  final double? minTemperature;
  final double? maxTemperature;
  final int humidity;
  final double? precipitationChance; // percentage
  final double? precipitationAmount; // in mm
  final WeatherCondition condition;
  final String description;
  final String? iconCode;
  final double? windSpeed;
  final int? windDirection;

  const WeatherForecast({
    required this.id,
    required this.forecastTime,
    required this.temperature,
    this.minTemperature,
    this.maxTemperature,
    required this.humidity,
    this.precipitationChance,
    this.precipitationAmount,
    required this.condition,
    required this.description,
    this.iconCode,
    this.windSpeed,
    this.windDirection,
  });

  WeatherForecast copyWith({
    String? id,
    DateTime? forecastTime,
    double? temperature,
    double? minTemperature,
    double? maxTemperature,
    int? humidity,
    double? precipitationChance,
    double? precipitationAmount,
    WeatherCondition? condition,
    String? description,
    String? iconCode,
    double? windSpeed,
    int? windDirection,
  }) {
    return WeatherForecast(
      id: id ?? this.id,
      forecastTime: forecastTime ?? this.forecastTime,
      temperature: temperature ?? this.temperature,
      minTemperature: minTemperature ?? this.minTemperature,
      maxTemperature: maxTemperature ?? this.maxTemperature,
      humidity: humidity ?? this.humidity,
      precipitationChance: precipitationChance ?? this.precipitationChance,
      precipitationAmount: precipitationAmount ?? this.precipitationAmount,
      condition: condition ?? this.condition,
      description: description ?? this.description,
      iconCode: iconCode ?? this.iconCode,
      windSpeed: windSpeed ?? this.windSpeed,
      windDirection: windDirection ?? this.windDirection,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'forecastTime': forecastTime.toIso8601String(),
      'temperature': temperature,
      'minTemperature': minTemperature,
      'maxTemperature': maxTemperature,
      'humidity': humidity,
      'precipitationChance': precipitationChance,
      'precipitationAmount': precipitationAmount,
      'condition': condition.name,
      'description': description,
      'iconCode': iconCode,
      'windSpeed': windSpeed,
      'windDirection': windDirection,
    };
  }

  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    return WeatherForecast(
      id: json['id'],
      forecastTime: DateTime.parse(json['forecastTime']),
      temperature: json['temperature'].toDouble(),
      minTemperature: json['minTemperature']?.toDouble(),
      maxTemperature: json['maxTemperature']?.toDouble(),
      humidity: json['humidity'],
      precipitationChance: json['precipitationChance']?.toDouble(),
      precipitationAmount: json['precipitationAmount']?.toDouble(),
      condition: WeatherCondition.values.byName(json['condition']),
      description: json['description'],
      iconCode: json['iconCode'],
      windSpeed: json['windSpeed']?.toDouble(),
      windDirection: json['windDirection'],
    );
  }
}

/// Air quality information
class AirQuality {
  final int aqi; // Air Quality Index
  final String level; // Good, Moderate, Unhealthy, etc.
  final double? pm25; // PM2.5 concentration in μg/m³
  final double? pm10; // PM10 concentration in μg/m³
  final double? o3; // Ozone concentration in μg/m³
  final double? no2; // NO2 concentration in μg/m³
  final double? so2; // SO2 concentration in μg/m³
  final double? co; // CO concentration in mg/m³
  final DateTime timestamp;

  AirQuality({
    required this.aqi,
    required this.level,
    this.pm25,
    this.pm10,
    this.o3,
    this.no2,
    this.so2,
    this.co,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  AirQuality copyWith({
    int? aqi,
    String? level,
    double? pm25,
    double? pm10,
    double? o3,
    double? no2,
    double? so2,
    double? co,
    DateTime? timestamp,
  }) {
    return AirQuality(
      aqi: aqi ?? this.aqi,
      level: level ?? this.level,
      pm25: pm25 ?? this.pm25,
      pm10: pm10 ?? this.pm10,
      o3: o3 ?? this.o3,
      no2: no2 ?? this.no2,
      so2: so2 ?? this.so2,
      co: co ?? this.co,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'aqi': aqi,
      'level': level,
      'pm25': pm25,
      'pm10': pm10,
      'o3': o3,
      'no2': no2,
      'so2': so2,
      'co': co,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory AirQuality.fromJson(Map<String, dynamic> json) {
    return AirQuality(
      aqi: json['aqi'],
      level: json['level'],
      pm25: json['pm25']?.toDouble(),
      pm10: json['pm10']?.toDouble(),
      o3: json['o3']?.toDouble(),
      no2: json['no2']?.toDouble(),
      so2: json['so2']?.toDouble(),
      co: json['co']?.toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

/// Weather alert information
class WeatherAlert {
  final String id;
  final String title;
  final String description;
  final AlertSeverity severity;
  final AlertType type;
  final DateTime startTime;
  final DateTime endTime;
  final List<String> affectedAreas;
  final String? source;
  final Map<String, dynamic>? metadata;

  const WeatherAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.severity,
    required this.type,
    required this.startTime,
    required this.endTime,
    this.affectedAreas = const [],
    this.source,
    this.metadata,
  });

  WeatherAlert copyWith({
    String? id,
    String? title,
    String? description,
    AlertSeverity? severity,
    AlertType? type,
    DateTime? startTime,
    DateTime? endTime,
    List<String>? affectedAreas,
    String? source,
    Map<String, dynamic>? metadata,
  }) {
    return WeatherAlert(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      severity: severity ?? this.severity,
      type: type ?? this.type,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      affectedAreas: affectedAreas ?? this.affectedAreas,
      source: source ?? this.source,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'severity': severity.name,
      'type': type.name,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'affectedAreas': affectedAreas,
      'source': source,
      'metadata': metadata,
    };
  }

  factory WeatherAlert.fromJson(Map<String, dynamic> json) {
    return WeatherAlert(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      severity: AlertSeverity.values.byName(json['severity']),
      type: AlertType.values.byName(json['type']),
      startTime: DateTime.parse(json['startTime']),
      endTime: DateTime.parse(json['endTime']),
      affectedAreas: List<String>.from(json['affectedAreas'] ?? []),
      source: json['source'],
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  bool get isActive {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }
}

/// Location information for weather data
class WeatherLocation {
  final String id;
  final String name;
  final String? country;
  final String? region;
  final double latitude;
  final double longitude;
  final String? timezone;
  final bool isDefault;
  final DateTime updatedAt;
  final DateTime createdAt;

  WeatherLocation({
    required this.id,
    required this.name,
    this.country,
    this.region,
    required this.latitude,
    required this.longitude,
    this.timezone,
    this.isDefault = false,
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  WeatherLocation copyWith({
    String? id,
    String? name,
    String? country,
    String? region,
    double? latitude,
    double? longitude,
    String? timezone,
    bool? isDefault,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return WeatherLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      country: country ?? this.country,
      region: region ?? this.region,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezone: timezone ?? this.timezone,
      isDefault: isDefault ?? this.isDefault,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'country': country,
      'region': region,
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'isDefault': isDefault,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory WeatherLocation.fromJson(Map<String, dynamic> json) {
    return WeatherLocation(
      id: json['id'],
      name: json['name'],
      country: json['country'],
      region: json['region'],
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
      timezone: json['timezone'],
      isDefault: json['isDefault'] ?? false,
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Weather preferences for the user
class WeatherPreferences {
  final String userId;
  final TemperatureUnit temperatureUnit;
  final WindSpeedUnit windSpeedUnit;
  final PressureUnit pressureUnit;
  final VisibilityUnit visibilityUnit;
  final bool showHourlyForecast;
  final bool show10DayForecast;
  final bool showAirQuality;
  final bool enableWeatherAlerts;
  final List<String> selectedMetrics;
  final DateTime updatedAt;

  WeatherPreferences({
    required this.userId,
    this.temperatureUnit = TemperatureUnit.celsius,
    this.windSpeedUnit = WindSpeedUnit.kmh,
    this.pressureUnit = PressureUnit.hpa,
    this.visibilityUnit = VisibilityUnit.km,
    this.showHourlyForecast = true,
    this.show10DayForecast = true,
    this.showAirQuality = true,
    this.enableWeatherAlerts = true,
    this.selectedMetrics = const [],
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  WeatherPreferences copyWith({
    String? userId,
    TemperatureUnit? temperatureUnit,
    WindSpeedUnit? windSpeedUnit,
    PressureUnit? pressureUnit,
    VisibilityUnit? visibilityUnit,
    bool? showHourlyForecast,
    bool? show10DayForecast,
    bool? showAirQuality,
    bool? enableWeatherAlerts,
    List<String>? selectedMetrics,
    DateTime? updatedAt,
  }) {
    return WeatherPreferences(
      userId: userId ?? this.userId,
      temperatureUnit: temperatureUnit ?? this.temperatureUnit,
      windSpeedUnit: windSpeedUnit ?? this.windSpeedUnit,
      pressureUnit: pressureUnit ?? this.pressureUnit,
      visibilityUnit: visibilityUnit ?? this.visibilityUnit,
      showHourlyForecast: showHourlyForecast ?? this.showHourlyForecast,
      show10DayForecast: show10DayForecast ?? this.show10DayForecast,
      showAirQuality: showAirQuality ?? this.showAirQuality,
      enableWeatherAlerts: enableWeatherAlerts ?? this.enableWeatherAlerts,
      selectedMetrics: selectedMetrics ?? this.selectedMetrics,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'temperatureUnit': temperatureUnit.name,
      'windSpeedUnit': windSpeedUnit.name,
      'pressureUnit': pressureUnit.name,
      'visibilityUnit': visibilityUnit.name,
      'showHourlyForecast': showHourlyForecast,
      'show10DayForecast': show10DayForecast,
      'showAirQuality': showAirQuality,
      'enableWeatherAlerts': enableWeatherAlerts,
      'selectedMetrics': selectedMetrics,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory WeatherPreferences.fromJson(Map<String, dynamic> json) {
    return WeatherPreferences(
      userId: json['userId'],
      temperatureUnit:
          TemperatureUnit.values.byName(json['temperatureUnit'] ?? 'celsius'),
      windSpeedUnit:
          WindSpeedUnit.values.byName(json['windSpeedUnit'] ?? 'kmh'),
      pressureUnit: PressureUnit.values.byName(json['pressureUnit'] ?? 'hpa'),
      visibilityUnit:
          VisibilityUnit.values.byName(json['visibilityUnit'] ?? 'km'),
      showHourlyForecast: json['showHourlyForecast'] ?? true,
      show10DayForecast: json['show10DayForecast'] ?? true,
      showAirQuality: json['showAirQuality'] ?? true,
      enableWeatherAlerts: json['enableWeatherAlerts'] ?? true,
      selectedMetrics: List<String>.from(json['selectedMetrics'] ?? []),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
}

/// Enums for weather data
enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  overcast,
  mist,
  fog,
  drizzle,
  lightRain,
  rain,
  heavyRain,
  thunderstorm,
  snow,
  sleet,
  hail,
  blizzard,
  sandstorm,
  tornado,
  hurricane
}

enum AlertSeverity { minor, moderate, severe, extreme }

enum AlertType {
  weather,
  flood,
  storm,
  heat,
  cold,
  wind,
  snow,
  ice,
  fog,
  fire,
  airQuality
}

enum TemperatureUnit { celsius, fahrenheit, kelvin }

enum WindSpeedUnit { kmh, mph, ms, knots }

enum PressureUnit { hpa, inhg, mmhg, kpa }

enum VisibilityUnit { km, miles }
