import '../storage/base_storage.dart';

/// Enhanced User model for comprehensive profile management
class User extends SyncableItem {
  @override
  final String id;
  final String name;
  final String email;
  final String? username;
  final String? profilePictureUrl;
  final String? phoneNumber;
  
  // Physical attributes
  final double? height; // in cm
  final double? weight; // in kg
  final int? age;
  final Gender? gender;
  final DateTime? dateOfBirth;
  
  // Preferences
  final UserPreferences preferences;
  final DietType dietType;
  final ActivityLevel activityLevel;
  
  // Goals
  final double? targetWeight;
  final double? dailyCalorieGoal;
  final Map<String, double>? macroGoals; // protein, carbs, fats in grams
  
  // Metadata
  @override
  final DateTime updatedAt;
  final DateTime createdAt;
  @override
  final SyncStatus syncStatus;
  final String? avatarPath;
  
  User({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.profilePictureUrl,
    this.phoneNumber,
    this.height,
    this.weight,
    this.age,
    this.gender,
    this.dateOfBirth,
    required this.preferences,
    this.dietType = DietType.regular,
    this.activityLevel = ActivityLevel.moderate,
    this.targetWeight,
    this.dailyCalorieGoal,
    this.macroGoals,
    DateTime? updatedAt,
    DateTime? createdAt,
    this.syncStatus = SyncStatus.synced,
    this.avatarPath,
  }) : updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  // Calculated properties
  double? get bmi {
    if (height == null || weight == null) return null;
    final heightInM = height! / 100;
    return weight! / (heightInM * heightInM);
  }
  
  int? get calculatedAge {
    if (age != null) return age;
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    int calculatedAge = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month || 
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      calculatedAge--;
    }
    return calculatedAge;
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? username,
    String? profilePictureUrl,
    String? phoneNumber,
    double? height,
    double? weight,
    int? age,
    Gender? gender,
    DateTime? dateOfBirth,
    UserPreferences? preferences,
    DietType? dietType,
    ActivityLevel? activityLevel,
    double? targetWeight,
    double? dailyCalorieGoal,
    Map<String, double>? macroGoals,
    DateTime? updatedAt,
    DateTime? createdAt,
    SyncStatus? syncStatus,
    String? avatarPath,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      preferences: preferences ?? this.preferences,
      dietType: dietType ?? this.dietType,
      activityLevel: activityLevel ?? this.activityLevel,
      targetWeight: targetWeight ?? this.targetWeight,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      macroGoals: macroGoals ?? this.macroGoals,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'username': username,
      'profilePictureUrl': profilePictureUrl,
      'phoneNumber': phoneNumber,
      'height': height,
      'weight': weight,
      'age': age,
      'gender': gender?.name,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'preferences': preferences.toJson(),
      'dietType': dietType.name,
      'activityLevel': activityLevel.name,
      'targetWeight': targetWeight,
      'dailyCalorieGoal': dailyCalorieGoal,
      'macroGoals': macroGoals,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'syncStatus': syncStatus.name,
      'avatarPath': avatarPath,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      username: json['username'],
      profilePictureUrl: json['profilePictureUrl'],
      phoneNumber: json['phoneNumber'],
      height: json['height']?.toDouble(),
      weight: json['weight']?.toDouble(),
      age: json['age'],
      gender: json['gender'] != null ? Gender.values.byName(json['gender']) : null,
      dateOfBirth: json['dateOfBirth'] != null ? DateTime.parse(json['dateOfBirth']) : null,
      preferences: UserPreferences.fromJson(json['preferences'] ?? {}),
      dietType: DietType.values.byName(json['dietType'] ?? 'regular'),
      activityLevel: ActivityLevel.values.byName(json['activityLevel'] ?? 'moderate'),
      targetWeight: json['targetWeight']?.toDouble(),
      dailyCalorieGoal: json['dailyCalorieGoal']?.toDouble(),
      macroGoals: json['macroGoals'] != null ? Map<String, double>.from(json['macroGoals']) : null,
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
      syncStatus: SyncStatus.values.byName(json['syncStatus'] ?? 'synced'),
      avatarPath: json['avatarPath'],
    );
  }
  
  @override
  User updateSyncStatus(SyncStatus status) {
    return copyWith(syncStatus: status);
  }
}

/// User preferences for app customization
class UserPreferences {
  final String theme; // light, dark, system
  final String language; // en, es, fr, etc.
  final String temperatureUnit; // celsius, fahrenheit
  final String heightUnit; // cm, ft
  final String weightUnit; // kg, lbs
  final Map<String, bool> notifications;
  final String dateFormat; // dd/mm/yyyy, mm/dd/yyyy
  final String timeFormat; // 12h, 24h
  
  const UserPreferences({
    this.theme = 'system',
    this.language = 'en',
    this.temperatureUnit = 'celsius',
    this.heightUnit = 'cm',
    this.weightUnit = 'kg',
    this.notifications = const {},
    this.dateFormat = 'dd/mm/yyyy',
    this.timeFormat = '24h',
  });

  UserPreferences copyWith({
    String? theme,
    String? language,
    String? temperatureUnit,
    String? heightUnit,
    String? weightUnit,
    Map<String, bool>? notifications,
    String? dateFormat,
    String? timeFormat,
  }) {
    return UserPreferences(
      theme: theme ?? this.theme,
      language: language ?? this.language,
      temperatureUnit: temperatureUnit ?? this.temperatureUnit,
      heightUnit: heightUnit ?? this.heightUnit,
      weightUnit: weightUnit ?? this.weightUnit,
      notifications: notifications ?? this.notifications,
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'theme': theme,
      'language': language,
      'temperatureUnit': temperatureUnit,
      'heightUnit': heightUnit,
      'weightUnit': weightUnit,
      'notifications': notifications,
      'dateFormat': dateFormat,
      'timeFormat': timeFormat,
    };
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      theme: json['theme'] ?? 'system',
      language: json['language'] ?? 'en',
      temperatureUnit: json['temperatureUnit'] ?? 'celsius',
      heightUnit: json['heightUnit'] ?? 'cm',
      weightUnit: json['weightUnit'] ?? 'kg',
      notifications: Map<String, bool>.from(json['notifications'] ?? {}),
      dateFormat: json['dateFormat'] ?? 'dd/mm/yyyy',
      timeFormat: json['timeFormat'] ?? '24h',
    );
  }
}

/// Authentication tokens
class AuthTokens {
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAt;
  final String tokenType;
  final List<String> scopes;
  
  const AuthTokens({
    required this.accessToken,
    this.refreshToken,
    required this.expiresAt,
    this.tokenType = 'Bearer',
    this.scopes = const [],
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => !isExpired;

  AuthTokens copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
    String? tokenType,
    List<String>? scopes,
  }) {
    return AuthTokens(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
      tokenType: tokenType ?? this.tokenType,
      scopes: scopes ?? this.scopes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'expiresAt': expiresAt.toIso8601String(),
      'tokenType': tokenType,
      'scopes': scopes,
    };
  }

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['accessToken'],
      refreshToken: json['refreshToken'],
      expiresAt: DateTime.parse(json['expiresAt']),
      tokenType: json['tokenType'] ?? 'Bearer',
      scopes: List<String>.from(json['scopes'] ?? []),
    );
  }
}

/// Enums for user data
enum Gender { male, female, other, preferNotToSay }

enum DietType { 
  regular, 
  vegetarian, 
  vegan, 
  keto, 
  paleo, 
  mediterranean, 
  lowCarb, 
  glutenFree,
  dairyfree,
  nutFree 
}

enum ActivityLevel { 
  sedentary,    // little or no exercise
  light,        // light exercise 1-3 days/week
  moderate,     // moderate exercise 3-5 days/week
  active,       // hard exercise 6-7 days/week
  veryActive    // very hard exercise, physical job
}

/// User session data
class UserSession {
  final String sessionId;
  final String userId;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final String deviceId;
  final String? deviceName;
  final Map<String, dynamic> metadata;
  
  const UserSession({
    required this.sessionId,
    required this.userId,
    required this.createdAt,
    required this.lastActiveAt,
    required this.deviceId,
    this.deviceName,
    this.metadata = const {},
  });

  UserSession copyWith({
    String? sessionId,
    String? userId,
    DateTime? createdAt,
    DateTime? lastActiveAt,
    String? deviceId,
    String? deviceName,
    Map<String, dynamic>? metadata,
  }) {
    return UserSession(
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sessionId': sessionId,
      'userId': userId,
      'createdAt': createdAt.toIso8601String(),
      'lastActiveAt': lastActiveAt.toIso8601String(),
      'deviceId': deviceId,
      'deviceName': deviceName,
      'metadata': metadata,
    };
  }

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      sessionId: json['sessionId'],
      userId: json['userId'],
      createdAt: DateTime.parse(json['createdAt']),
      lastActiveAt: DateTime.parse(json['lastActiveAt']),
      deviceId: json['deviceId'],
      deviceName: json['deviceName'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }
}