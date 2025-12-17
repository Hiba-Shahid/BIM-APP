import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/onboarding_models.dart';
import '../storage/base_storage.dart';

/// Storage for onboarding progress and tutorial data
class OnboardingStore {
  static const String _progressKey = 'onboarding_progress_';
  static const String _tutorialKey = 'tutorial_progress_';
  static const String _settingsKey = 'app_settings_';
  static const String _deviceInfoKey = 'device_info_';
  static const String _completedKey = 'onboarding_completed';
  
  late SharedPreferences _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Save onboarding progress
  Future<StorageResult<void>> saveProgress(OnboardingProgress progress) async {
    try {
      final key = _progressKey + progress.userId;
      final json = jsonEncode(progress.toJson());
      await _prefs.setString(key, json);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save onboarding progress: $e');
    }
  }

  /// Get onboarding progress
  Future<StorageResult<OnboardingProgress?>> getProgress(String userId) async {
    try {
      final key = _progressKey + userId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final progress = OnboardingProgress.fromJson(data);
      
      return StorageResult.success(progress);
    } catch (e) {
      return StorageResult.failure('Failed to get onboarding progress: $e');
    }
  }

  /// Update specific onboarding step
  Future<StorageResult<OnboardingProgress>> updateStep(
    String userId, 
    String stepId, 
    OnboardingStep step
  ) async {
    try {
      final progressResult = await getProgress(userId);
      
      OnboardingProgress progress;
      if (progressResult.data == null) {
        // Create new progress if it doesn't exist
        progress = OnboardingProgress(
          userId: userId,
          steps: {stepId: step},
        );
      } else {
        progress = progressResult.data!;
        final updatedSteps = Map<String, OnboardingStep>.from(progress.steps);
        updatedSteps[stepId] = step;
        
        // Update completion status
        final completedSteps = updatedSteps.values.where((s) => s.isCompleted).length;
        final isCompleted = completedSteps == updatedSteps.length;
        
        progress = progress.copyWith(
          steps: updatedSteps,
          isCompleted: isCompleted,
          completedAt: isCompleted ? DateTime.now() : null,
        );
      }
      
      await saveProgress(progress);
      return StorageResult.success(progress);
    } catch (e) {
      return StorageResult.failure('Failed to update onboarding step: $e');
    }
  }

  /// Mark step as completed
  Future<StorageResult<OnboardingProgress>> completeStep(
    String userId, 
    String stepId
  ) async {
    try {
      final progressResult = await getProgress(userId);
      if (progressResult.data == null) {
        return StorageResult.failure('Onboarding progress not found');
      }
      
      final progress = progressResult.data!;
      final step = progress.steps[stepId];
      if (step == null) {
        return StorageResult.failure('Step not found');
      }
      
      final completedStep = step.copyWith(
        isCompleted: true,
        completedAt: DateTime.now(),
      );
      
      return await updateStep(userId, stepId, completedStep);
    } catch (e) {
      return StorageResult.failure('Failed to complete step: $e');
    }
  }

  /// Check if onboarding is completed
  Future<StorageResult<bool>> isOnboardingCompleted(String userId) async {
    try {
      final progressResult = await getProgress(userId);
      if (progressResult.data == null) {
        return StorageResult.success(false);
      }
      
      final progress = progressResult.data!;
      return StorageResult.success(progress.isCompleted);
    } catch (e) {
      return StorageResult.failure('Failed to check onboarding completion: $e');
    }
  }

  /// Save tutorial progress
  Future<StorageResult<void>> saveTutorialProgress(TutorialProgress progress) async {
    try {
      final key = _tutorialKey + progress.userId;
      final json = jsonEncode(progress.toJson());
      await _prefs.setString(key, json);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save tutorial progress: $e');
    }
  }

  /// Get tutorial progress
  Future<StorageResult<TutorialProgress?>> getTutorialProgress(String userId) async {
    try {
      final key = _tutorialKey + userId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final progress = TutorialProgress.fromJson(data);
      
      return StorageResult.success(progress);
    } catch (e) {
      return StorageResult.failure('Failed to get tutorial progress: $e');
    }
  }

  /// Update tutorial step
  Future<StorageResult<TutorialProgress>> updateTutorialStep(
    String userId, 
    String tutorialId, 
    TutorialStep step
  ) async {
    try {
      final progressResult = await getTutorialProgress(userId);
      
      TutorialProgress progress;
      if (progressResult.data == null) {
        progress = TutorialProgress(
          userId: userId,
          tutorials: {tutorialId: step},
        );
      } else {
        progress = progressResult.data!;
        final updatedTutorials = Map<String, TutorialStep>.from(progress.tutorials);
        updatedTutorials[tutorialId] = step;
        
        progress = progress.copyWith(
          tutorials: updatedTutorials,
        );
      }
      
      await saveTutorialProgress(progress);
      return StorageResult.success(progress);
    } catch (e) {
      return StorageResult.failure('Failed to update tutorial step: $e');
    }
  }

  /// Mark tutorial as completed
  Future<StorageResult<TutorialProgress>> completeTutorial(
    String userId, 
    String tutorialId
  ) async {
    try {
      final progressResult = await getTutorialProgress(userId);
      
      TutorialProgress progress;
      if (progressResult.data == null) {
        progress = TutorialProgress(
          userId: userId,
          tutorials: {},
        );
      } else {
        progress = progressResult.data!;
      }
      
      final existingStep = progress.tutorials[tutorialId];
      final completedStep = TutorialStep(
        id: tutorialId,
        feature: existingStep?.feature ?? tutorialId,
        isCompleted: true,
        completedAt: DateTime.now(),
        viewCount: (existingStep?.viewCount ?? 0) + 1,
      );
      
      return await updateTutorialStep(userId, tutorialId, completedStep);
    } catch (e) {
      return StorageResult.failure('Failed to complete tutorial: $e');
    }
  }

  /// Skip tutorial
  Future<StorageResult<TutorialProgress>> skipTutorial(
    String userId, 
    String tutorialId
  ) async {
    try {
      final progressResult = await getTutorialProgress(userId);
      
      TutorialProgress progress;
      if (progressResult.data == null) {
        progress = TutorialProgress(
          userId: userId,
          tutorials: {},
        );
      } else {
        progress = progressResult.data!;
      }
      
      final existingStep = progress.tutorials[tutorialId];
      final skippedStep = TutorialStep(
        id: tutorialId,
        feature: existingStep?.feature ?? tutorialId,
        isSkipped: true,
        viewCount: (existingStep?.viewCount ?? 0) + 1,
      );
      
      return await updateTutorialStep(userId, tutorialId, skippedStep);
    } catch (e) {
      return StorageResult.failure('Failed to skip tutorial: $e');
    }
  }

  /// Save app settings
  Future<StorageResult<void>> saveAppSettings(AppSettings settings) async {
    try {
      final key = _settingsKey + settings.userId;
      final json = jsonEncode(settings.toJson());
      await _prefs.setString(key, json);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save app settings: $e');
    }
  }

  /// Get app settings
  Future<StorageResult<AppSettings?>> getAppSettings(String userId) async {
    try {
      final key = _settingsKey + userId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final settings = AppSettings.fromJson(data);
      
      return StorageResult.success(settings);
    } catch (e) {
      return StorageResult.failure('Failed to get app settings: $e');
    }
  }

  /// Update app preference
  Future<StorageResult<AppSettings>> updatePreference(
    String userId, 
    String key, 
    dynamic value
  ) async {
    try {
      final settingsResult = await getAppSettings(userId);
      
      AppSettings settings;
      if (settingsResult.data == null) {
        settings = AppSettings(
          userId: userId,
          preferences: {key: value},
        );
      } else {
        settings = settingsResult.data!;
        final updatedPreferences = Map<String, dynamic>.from(settings.preferences);
        updatedPreferences[key] = value;
        
        settings = settings.copyWith(
          preferences: updatedPreferences,
        );
      }
      
      await saveAppSettings(settings);
      return StorageResult.success(settings);
    } catch (e) {
      return StorageResult.failure('Failed to update preference: $e');
    }
  }

  /// Update permission
  Future<StorageResult<AppSettings>> updatePermission(
    String userId, 
    String permission, 
    bool granted
  ) async {
    try {
      final settingsResult = await getAppSettings(userId);
      
      AppSettings settings;
      if (settingsResult.data == null) {
        settings = AppSettings(
          userId: userId,
          permissions: {permission: granted},
        );
      } else {
        settings = settingsResult.data!;
        final updatedPermissions = Map<String, bool>.from(settings.permissions);
        updatedPermissions[permission] = granted;
        
        settings = settings.copyWith(
          permissions: updatedPermissions,
        );
      }
      
      await saveAppSettings(settings);
      return StorageResult.success(settings);
    } catch (e) {
      return StorageResult.failure('Failed to update permission: $e');
    }
  }

  /// Save device information
  Future<StorageResult<void>> saveDeviceInfo(DeviceInfo deviceInfo) async {
    try {
      final key = _deviceInfoKey + deviceInfo.deviceId;
      final json = jsonEncode(deviceInfo.toJson());
      await _prefs.setString(key, json);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save device info: $e');
    }
  }

  /// Get device information
  Future<StorageResult<DeviceInfo?>> getDeviceInfo(String deviceId) async {
    try {
      final key = _deviceInfoKey + deviceId;
      final json = _prefs.getString(key);
      
      if (json == null) {
        return StorageResult.success(null);
      }
      
      final data = jsonDecode(json);
      final deviceInfo = DeviceInfo.fromJson(data);
      
      return StorageResult.success(deviceInfo);
    } catch (e) {
      return StorageResult.failure('Failed to get device info: $e');
    }
  }

  /// Clear all onboarding data for a user
  Future<StorageResult<void>> clearUserData(String userId) async {
    try {
      await _prefs.remove(_progressKey + userId);
      await _prefs.remove(_tutorialKey + userId);
      await _prefs.remove(_settingsKey + userId);
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear user onboarding data: $e');
    }
  }

  /// Clear all onboarding data
  Future<StorageResult<void>> clearAll() async {
    try {
      final keys = _prefs.getKeys().where((key) =>
          key.startsWith(_progressKey) ||
          key.startsWith(_tutorialKey) ||
          key.startsWith(_settingsKey) ||
          key.startsWith(_deviceInfoKey) ||
          key == _completedKey
      ).toList();
      
      for (final key in keys) {
        await _prefs.remove(key);
      }
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear onboarding store: $e');
    }
  }

  /// Get onboarding completion status across all users
  Future<StorageResult<bool>> isAnyOnboardingCompleted() async {
    try {
      final keys = _prefs.getKeys()
          .where((key) => key.startsWith(_progressKey))
          .toList();
      
      for (final key in keys) {
        final json = _prefs.getString(key);
        if (json != null) {
          try {
            final data = jsonDecode(json);
            final progress = OnboardingProgress.fromJson(data);
            if (progress.isCompleted) {
              return StorageResult.success(true);
            }
          } catch (e) {
            // Skip corrupted entries
            continue;
          }
        }
      }
      
      return StorageResult.success(false);
    } catch (e) {
      return StorageResult.failure('Failed to check onboarding completion: $e');
    }
  }

  /// Reset onboarding for a user
  Future<StorageResult<void>> resetOnboarding(String userId) async {
    try {
      await _prefs.remove(_progressKey + userId);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to reset onboarding: $e');
    }
  }

  /// Get all tutorial completion status
  Future<StorageResult<Map<String, bool>>> getTutorialCompletionStatus(
    String userId
  ) async {
    try {
      final progressResult = await getTutorialProgress(userId);
      
      final completionStatus = <String, bool>{};
      
      if (progressResult.data != null) {
        final progress = progressResult.data!;
        for (final entry in progress.tutorials.entries) {
          completionStatus[entry.key] = entry.value.isCompleted || entry.value.isSkipped;
        }
      }
      
      return StorageResult.success(completionStatus);
    } catch (e) {
      return StorageResult.failure('Failed to get tutorial completion status: $e');
    }
  }
}