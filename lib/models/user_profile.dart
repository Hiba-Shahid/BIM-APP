enum DietType {
  regular('Regular'),
  vegetarian('Vegetarian'),
  vegan('Vegan'),
  keto('Keto'),
  paleo('Paleo'),
  mediterranean('Mediterranean'),
  lowCarb('Low Carb'),
  glutenFree('Gluten Free');

  const DietType(this.displayName);
  final String displayName;
}

enum HeightUnit {
  cm('cm'),
  ft('ft');

  const HeightUnit(this.symbol);
  final String symbol;
}

enum WeightUnit {
  kg('kg'),
  lbs('lbs');

  const WeightUnit(this.symbol);
  final String symbol;
}

class NotificationSettings {
  final bool dailyCalorieReminders;
  final bool mealLoggingReminders;
  final bool goalAchievementNotifications;
  final bool weeklyProgressReports;
  final String calorieReminderTime; // Format: "HH:mm"
  final String mealReminderTime; // Format: "HH:mm"

  NotificationSettings({
    this.dailyCalorieReminders = true,
    this.mealLoggingReminders = true,
    this.goalAchievementNotifications = true,
    this.weeklyProgressReports = true,
    this.calorieReminderTime = "08:00",
    this.mealReminderTime = "12:00",
  });

  NotificationSettings copyWith({
    bool? dailyCalorieReminders,
    bool? mealLoggingReminders,
    bool? goalAchievementNotifications,
    bool? weeklyProgressReports,
    String? calorieReminderTime,
    String? mealReminderTime,
  }) {
    return NotificationSettings(
      dailyCalorieReminders: dailyCalorieReminders ?? this.dailyCalorieReminders,
      mealLoggingReminders: mealLoggingReminders ?? this.mealLoggingReminders,
      goalAchievementNotifications: goalAchievementNotifications ?? this.goalAchievementNotifications,
      weeklyProgressReports: weeklyProgressReports ?? this.weeklyProgressReports,
      calorieReminderTime: calorieReminderTime ?? this.calorieReminderTime,
      mealReminderTime: mealReminderTime ?? this.mealReminderTime,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyCalorieReminders': dailyCalorieReminders,
      'mealLoggingReminders': mealLoggingReminders,
      'goalAchievementNotifications': goalAchievementNotifications,
      'weeklyProgressReports': weeklyProgressReports,
      'calorieReminderTime': calorieReminderTime,
      'mealReminderTime': mealReminderTime,
    };
  }

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      dailyCalorieReminders: json['dailyCalorieReminders'] ?? true,
      mealLoggingReminders: json['mealLoggingReminders'] ?? true,
      goalAchievementNotifications: json['goalAchievementNotifications'] ?? true,
      weeklyProgressReports: json['weeklyProgressReports'] ?? true,
      calorieReminderTime: json['calorieReminderTime'] ?? "08:00",
      mealReminderTime: json['mealReminderTime'] ?? "12:00",
    );
  }
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? username;
  final DateTime? dateOfBirth;
  final double height; // Always stored in cm for consistency
  final double weight; // Always stored in kg for consistency
  final HeightUnit preferredHeightUnit;
  final WeightUnit preferredWeightUnit;
  final DietType dietType;
  final String? profilePictureUrl;
  final String? profilePicturePath; // Local file path
  final NotificationSettings notificationSettings;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.username,
    this.dateOfBirth,
    required this.height,
    required this.weight,
    this.preferredHeightUnit = HeightUnit.cm,
    this.preferredWeightUnit = WeightUnit.kg,
    this.dietType = DietType.regular,
    this.profilePictureUrl,
    this.profilePicturePath,
    NotificationSettings? notificationSettings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : notificationSettings = notificationSettings ?? NotificationSettings(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? username,
    DateTime? dateOfBirth,
    double? height,
    double? weight,
    HeightUnit? preferredHeightUnit,
    WeightUnit? preferredWeightUnit,
    DietType? dietType,
    String? profilePictureUrl,
    String? profilePicturePath,
    NotificationSettings? notificationSettings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      username: username ?? this.username,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      preferredHeightUnit: preferredHeightUnit ?? this.preferredHeightUnit,
      preferredWeightUnit: preferredWeightUnit ?? this.preferredWeightUnit,
      dietType: dietType ?? this.dietType,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      profilePicturePath: profilePicturePath ?? this.profilePicturePath,
      notificationSettings: notificationSettings ?? this.notificationSettings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Age calculation
  int? get age {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    int age = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month || 
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      age--;
    }
    return age;
  }

  // Height conversion helpers
  double get displayHeight {
    switch (preferredHeightUnit) {
      case HeightUnit.cm:
        return height;
      case HeightUnit.ft:
        return height / 30.48; // Convert cm to feet
    }
  }

  String get formattedHeight {
    switch (preferredHeightUnit) {
      case HeightUnit.cm:
        return '${height.toInt()} cm';
      case HeightUnit.ft:
        final totalInches = height / 2.54;
        final feet = (totalInches / 12).floor();
        final inches = (totalInches % 12).round();
        return '$feet\'$inches"';
    }
  }

  // Weight conversion helpers
  double get displayWeight {
    switch (preferredWeightUnit) {
      case WeightUnit.kg:
        return weight;
      case WeightUnit.lbs:
        return weight * 2.20462; // Convert kg to lbs
    }
  }

  String get formattedWeight {
    switch (preferredWeightUnit) {
      case WeightUnit.kg:
        return '${weight.toStringAsFixed(1)} kg';
      case WeightUnit.lbs:
        return '${(weight * 2.20462).toStringAsFixed(1)} lbs';
    }
  }

  // BMI calculation
  double get bmi {
    final heightInMeters = height / 100;
    return weight / (heightInMeters * heightInMeters);
  }

  String get bmiCategory {
    final bmiValue = bmi;
    if (bmiValue < 18.5) return 'Underweight';
    if (bmiValue < 25) return 'Normal weight';
    if (bmiValue < 30) return 'Overweight';
    return 'Obese';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'username': username,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'height': height,
      'weight': weight,
      'preferredHeightUnit': preferredHeightUnit.name,
      'preferredWeightUnit': preferredWeightUnit.name,
      'dietType': dietType.name,
      'profilePictureUrl': profilePictureUrl,
      'profilePicturePath': profilePicturePath,
      'notificationSettings': notificationSettings.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      username: json['username'],
      dateOfBirth: json['dateOfBirth'] != null 
          ? DateTime.parse(json['dateOfBirth'])
          : null,
      height: json['height']?.toDouble() ?? 170.0,
      weight: json['weight']?.toDouble() ?? 70.0,
      preferredHeightUnit: HeightUnit.values.firstWhere(
        (unit) => unit.name == json['preferredHeightUnit'],
        orElse: () => HeightUnit.cm,
      ),
      preferredWeightUnit: WeightUnit.values.firstWhere(
        (unit) => unit.name == json['preferredWeightUnit'],
        orElse: () => WeightUnit.kg,
      ),
      dietType: DietType.values.firstWhere(
        (type) => type.name == json['dietType'],
        orElse: () => DietType.regular,
      ),
      profilePictureUrl: json['profilePictureUrl'],
      profilePicturePath: json['profilePicturePath'],
      notificationSettings: json['notificationSettings'] != null
          ? NotificationSettings.fromJson(json['notificationSettings'])
          : NotificationSettings(),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }

  // Create default profile
  factory UserProfile.defaultProfile({
    required String id,
    required String name,
    required String email,
  }) {
    return UserProfile(
      id: id,
      name: name,
      email: email,
      height: 170.0, // Default height in cm
      weight: 70.0,  // Default weight in kg
    );
  }
}