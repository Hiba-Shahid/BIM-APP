/// Onboarding progress tracking
class OnboardingProgress {
  final String userId;
  final Map<String, OnboardingStep> steps;
  final int currentStepIndex;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime updatedAt;
  final DateTime createdAt;

  OnboardingProgress({
    required this.userId,
    required this.steps,
    this.currentStepIndex = 0,
    this.isCompleted = false,
    this.completedAt,
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  OnboardingProgress copyWith({
    String? userId,
    Map<String, OnboardingStep>? steps,
    int? currentStepIndex,
    bool? isCompleted,
    DateTime? completedAt,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return OnboardingProgress(
      userId: userId ?? this.userId,
      steps: steps ?? this.steps,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'steps': steps.map((key, value) => MapEntry(key, value.toJson())),
      'currentStepIndex': currentStepIndex,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory OnboardingProgress.fromJson(Map<String, dynamic> json) {
    return OnboardingProgress(
      userId: json['userId'],
      steps: Map<String, OnboardingStep>.from(json['steps']?.map(
              (key, value) => MapEntry(key, OnboardingStep.fromJson(value))) ??
          {}),
      currentStepIndex: json['currentStepIndex'] ?? 0,
      isCompleted: json['isCompleted'] ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  double get progressPercentage {
    if (steps.isEmpty) return 0;
    final completedSteps =
        steps.values.where((step) => step.isCompleted).length;
    return completedSteps / steps.length;
  }
}

/// Individual onboarding step
class OnboardingStep {
  final String id;
  final String title;
  final String description;
  final OnboardingStepType type;
  final bool isRequired;
  final bool isCompleted;
  final DateTime? completedAt;
  final Map<String, dynamic>? data;
  final List<String>? validationRules;

  const OnboardingStep({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    this.isRequired = true,
    this.isCompleted = false,
    this.completedAt,
    this.data,
    this.validationRules,
  });

  OnboardingStep copyWith({
    String? id,
    String? title,
    String? description,
    OnboardingStepType? type,
    bool? isRequired,
    bool? isCompleted,
    DateTime? completedAt,
    Map<String, dynamic>? data,
    List<String>? validationRules,
  }) {
    return OnboardingStep(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      isRequired: isRequired ?? this.isRequired,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      data: data ?? this.data,
      validationRules: validationRules ?? this.validationRules,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.name,
      'isRequired': isRequired,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
      'data': data,
      'validationRules': validationRules,
    };
  }

  factory OnboardingStep.fromJson(Map<String, dynamic> json) {
    return OnboardingStep(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      type: OnboardingStepType.values.byName(json['type']),
      isRequired: json['isRequired'] ?? true,
      isCompleted: json['isCompleted'] ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      data:
          json['data'] != null ? Map<String, dynamic>.from(json['data']) : null,
      validationRules: json['validationRules'] != null
          ? List<String>.from(json['validationRules'])
          : null,
    );
  }
}

/// Tutorial progress for feature guidance
class TutorialProgress {
  final String userId;
  final Map<String, TutorialStep> tutorials;
  final DateTime updatedAt;
  final DateTime createdAt;

  TutorialProgress({
    required this.userId,
    required this.tutorials,
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  TutorialProgress copyWith({
    String? userId,
    Map<String, TutorialStep>? tutorials,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return TutorialProgress(
      userId: userId ?? this.userId,
      tutorials: tutorials ?? this.tutorials,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'tutorials': tutorials.map((key, value) => MapEntry(key, value.toJson())),
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TutorialProgress.fromJson(Map<String, dynamic> json) {
    return TutorialProgress(
      userId: json['userId'],
      tutorials: Map<String, TutorialStep>.from(json['tutorials']?.map(
              (key, value) => MapEntry(key, TutorialStep.fromJson(value))) ??
          {}),
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Individual tutorial step
class TutorialStep {
  final String id;
  final String feature; // e.g., 'food_logging', 'profile_setup'
  final bool isCompleted;
  final bool isSkipped;
  final DateTime? completedAt;
  final int? viewCount;

  const TutorialStep({
    required this.id,
    required this.feature,
    this.isCompleted = false,
    this.isSkipped = false,
    this.completedAt,
    this.viewCount = 0,
  });

  TutorialStep copyWith({
    String? id,
    String? feature,
    bool? isCompleted,
    bool? isSkipped,
    DateTime? completedAt,
    int? viewCount,
  }) {
    return TutorialStep(
      id: id ?? this.id,
      feature: feature ?? this.feature,
      isCompleted: isCompleted ?? this.isCompleted,
      isSkipped: isSkipped ?? this.isSkipped,
      completedAt: completedAt ?? this.completedAt,
      viewCount: viewCount ?? this.viewCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'feature': feature,
      'isCompleted': isCompleted,
      'isSkipped': isSkipped,
      'completedAt': completedAt?.toIso8601String(),
      'viewCount': viewCount,
    };
  }

  factory TutorialStep.fromJson(Map<String, dynamic> json) {
    return TutorialStep(
      id: json['id'],
      feature: json['feature'],
      isCompleted: json['isCompleted'] ?? false,
      isSkipped: json['isSkipped'] ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      viewCount: json['viewCount'] ?? 0,
    );
  }
}

/// App preferences and settings
class AppSettings {
  final String userId;
  final Map<String, dynamic> preferences;
  final Map<String, bool> permissions;
  final Map<String, dynamic> featureFlags;
  final DateTime updatedAt;
  final DateTime createdAt;

  AppSettings({
    required this.userId,
    this.preferences = const {},
    this.permissions = const {},
    this.featureFlags = const {},
    DateTime? updatedAt,
    DateTime? createdAt,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  AppSettings copyWith({
    String? userId,
    Map<String, dynamic>? preferences,
    Map<String, bool>? permissions,
    Map<String, dynamic>? featureFlags,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return AppSettings(
      userId: userId ?? this.userId,
      preferences: preferences ?? this.preferences,
      permissions: permissions ?? this.permissions,
      featureFlags: featureFlags ?? this.featureFlags,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'preferences': preferences,
      'permissions': permissions,
      'featureFlags': featureFlags,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      userId: json['userId'],
      preferences: Map<String, dynamic>.from(json['preferences'] ?? {}),
      permissions: Map<String, bool>.from(json['permissions'] ?? {}),
      featureFlags: Map<String, dynamic>.from(json['featureFlags'] ?? {}),
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Device information
class DeviceInfo {
  final String deviceId;
  final String platform; // iOS, Android, Web
  final String osVersion;
  final String appVersion;
  final String? deviceName;
  final String? deviceModel;
  final bool isPushNotificationEnabled;
  final DateTime lastSeen;
  final DateTime registeredAt;

  DeviceInfo({
    required this.deviceId,
    required this.platform,
    required this.osVersion,
    required this.appVersion,
    this.deviceName,
    this.deviceModel,
    this.isPushNotificationEnabled = false,
    DateTime? lastSeen,
    DateTime? registeredAt,
  })  : lastSeen = lastSeen ?? DateTime.now(),
        registeredAt = registeredAt ?? DateTime.now();

  DeviceInfo copyWith({
    String? deviceId,
    String? platform,
    String? osVersion,
    String? appVersion,
    String? deviceName,
    String? deviceModel,
    bool? isPushNotificationEnabled,
    DateTime? lastSeen,
    DateTime? registeredAt,
  }) {
    return DeviceInfo(
      deviceId: deviceId ?? this.deviceId,
      platform: platform ?? this.platform,
      osVersion: osVersion ?? this.osVersion,
      appVersion: appVersion ?? this.appVersion,
      deviceName: deviceName ?? this.deviceName,
      deviceModel: deviceModel ?? this.deviceModel,
      isPushNotificationEnabled:
          isPushNotificationEnabled ?? this.isPushNotificationEnabled,
      lastSeen: lastSeen ?? this.lastSeen,
      registeredAt: registeredAt ?? this.registeredAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'platform': platform,
      'osVersion': osVersion,
      'appVersion': appVersion,
      'deviceName': deviceName,
      'deviceModel': deviceModel,
      'isPushNotificationEnabled': isPushNotificationEnabled,
      'lastSeen': lastSeen.toIso8601String(),
      'registeredAt': registeredAt.toIso8601String(),
    };
  }

  factory DeviceInfo.fromJson(Map<String, dynamic> json) {
    return DeviceInfo(
      deviceId: json['deviceId'],
      platform: json['platform'],
      osVersion: json['osVersion'],
      appVersion: json['appVersion'],
      deviceName: json['deviceName'],
      deviceModel: json['deviceModel'],
      isPushNotificationEnabled: json['isPushNotificationEnabled'] ?? false,
      lastSeen: DateTime.parse(json['lastSeen']),
      registeredAt: DateTime.parse(json['registeredAt']),
    );
  }
}

/// Enums for onboarding
enum OnboardingStepType {
  welcome,
  personalInfo,
  healthMetrics,
  goals,
  preferences,
  permissions,
  tutorial,
  completion
}
