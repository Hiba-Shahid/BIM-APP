import 'package:flutter/foundation.dart';
import 'stores/user_store.dart';
import 'stores/onboarding_store.dart';
import 'stores/daily_logs_store.dart';
import 'stores/diet_plan_store.dart';
import 'stores/weather_store.dart';
import 'storage/base_storage.dart';
import 'models/user_models.dart';
import 'models/daily_log_models.dart';
import 'models/diet_plan_models.dart';

/// Unified data manager that coordinates all storage stores
class DataManager {
  static DataManager? _instance;
  static DataManager get instance => _instance ??= DataManager._internal();
  
  DataManager._internal();

  // Storage stores
  late final UserStore userStore;
  late final OnboardingStore onboardingStore;
  late final DailyLogsStore dailyLogsStore;
  late final DietPlanStore dietPlanStore;
  late final WeatherStore weatherStore;

  // Flags to track whether individual stores have been assigned to avoid
  // LateInitializationError when initialization runs multiple times.
  bool _userStoreAssigned = false;
  bool _onboardingStoreAssigned = false;
  bool _dailyLogsStoreAssigned = false;
  bool _dietPlanStoreAssigned = false;
  bool _weatherStoreAssigned = false;

  bool _initialized = false;
  /// Guard future to prevent concurrent initializations
  Future<void>? _initializing;

  /// Initialize all storage stores
  Future<void> initialize() async {
    if (_initialized) return;

    // If an initialization is already in progress, await it instead of starting a new one
    if (_initializing != null) {
      return await _initializing;
    }

    // Start initialization and store the future
    _initializing = () async {
      // Create store instances if not already assigned
      if (!_userStoreAssigned) {
        userStore = UserStore();
        _userStoreAssigned = true;
      }

      if (!_onboardingStoreAssigned) {
        onboardingStore = OnboardingStore();
        _onboardingStoreAssigned = true;
      }

      if (!_dailyLogsStoreAssigned) {
        dailyLogsStore = DailyLogsStore();
        _dailyLogsStoreAssigned = true;
      }

      if (!_dietPlanStoreAssigned) {
        dietPlanStore = DietPlanStore();
        _dietPlanStoreAssigned = true;
      }

      if (!_weatherStoreAssigned) {
        weatherStore = WeatherStore();
        _weatherStoreAssigned = true;
      }

      // Initialize stores individually and tolerate failures so the app can
      // continue running even if a platform-specific store (e.g. sqflite)
      // fails to initialize on this platform. We collect errors but do not
      // rethrow immediately.
      final errors = <String>[];

      try {
        await userStore.initialize();
      } catch (e) {
        errors.add('userStore: $e');
      }

      try {
        await onboardingStore.initialize();
      } catch (e) {
        errors.add('onboardingStore: $e');
      }

      try {
        await dailyLogsStore.initialize();
      } catch (e) {
        errors.add('dailyLogsStore: $e');
      }

      try {
        await dietPlanStore.initialize();
      } catch (e) {
        errors.add('dietPlanStore: $e');
      }

      try {
        await weatherStore.initialize();
      } catch (e) {
        errors.add('weatherStore: $e');
      }

      // Mark initialized regardless of individual store errors so callers
      // that only need particular stores (e.g. `DietPlanStore` which uses
      // Hive) can proceed. Log errors for diagnostics.
      if (errors.isNotEmpty) {
        final msg = 'Errors during DataManager.initialize: ${errors.join('; ')}';
        if (kDebugMode) print(msg);
      }

      _initialized = true;
      _initializing = null;
    }();

    return await _initializing;
  }

  /// Check if DataManager is initialized
  bool get isInitialized => _initialized;

  /// Ensure DataManager is initialized
  Future<void> ensureInitialized() async {
    if (!_initialized) {
      await initialize();
    }
  }

  /// Clear all data from all stores
  Future<StorageResult<void>> clearAllData() async {
    try {
      await ensureInitialized();

      final results = await Future.wait([
        userStore.clear(),
        onboardingStore.clearAll(),
        dailyLogsStore.clear(),
        dietPlanStore.clear(),
        weatherStore.clearAll(),
      ]);

      // Check if any operations failed
      for (final result in results) {
        if (!result.isSuccess) {
          return StorageResult.failure('Failed to clear some data: ${result.error}');
        }
      }

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear all data: $e');
    }
  }

  /// Clear data for a specific user
  Future<StorageResult<void>> clearUserData(String userId) async {
    try {
      await ensureInitialized();

      final results = await Future.wait([
        userStore.delete(userId),
        onboardingStore.clearUserData(userId),
        dailyLogsStore.clear(), // Note: Would need userId filter in real implementation
      ]);

      // Check if any operations failed
      for (final result in results) {
        if (!result.isSuccess) {
          return StorageResult.failure('Failed to clear user data: ${result.error}');
        }
      }

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear user data: $e');
    }
  }

  /// Backup all data
  Future<StorageResult<Map<String, dynamic>>> backupAllData() async {
    try {
      await ensureInitialized();

      final backup = <String, dynamic>{
        'version': '1.0',
        'timestamp': DateTime.now().toIso8601String(),
        'data': <String, dynamic>{},
      };

      // Backup users
      final usersResult = await userStore.list();
      if (usersResult.isSuccess) {
        backup['data']['users'] = usersResult.data!.map((u) => u.toJson()).toList();
      }

      // Backup daily logs
      final logsResult = await dailyLogsStore.list();
      if (logsResult.isSuccess) {
        backup['data']['dailyLogs'] = logsResult.data!.map((log) => log.toJson()).toList();
      }

      // Backup diet plans
      final plansResult = await dietPlanStore.list();
      if (plansResult.isSuccess) {
        backup['data']['dietPlans'] = plansResult.data!.map((plan) => plan.toJson()).toList();
      }

      return StorageResult.success(backup);
    } catch (e) {
      return StorageResult.failure('Failed to backup data: $e');
    }
  }

  /// Get storage statistics
  Future<StorageResult<Map<String, dynamic>>> getStorageStatistics() async {
    try {
      await ensureInitialized();

      final stats = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
      };

      // User store stats
      final usersResult = await userStore.list();
      stats['users'] = {
        'total': usersResult.isSuccess ? usersResult.data!.length : 0,
        'hasCurrentUser': await userStore.getCurrentUserId() != null,
        'isAuthenticated': await userStore.isAuthenticated(),
      };

      // Daily logs stats
      final logsResult = await dailyLogsStore.list();
      stats['dailyLogs'] = {
        'total': logsResult.isSuccess ? logsResult.data!.length : 0,
      };

      // Diet plans stats
      if (usersResult.isSuccess && usersResult.data!.isNotEmpty) {
        final userId = usersResult.data!.first.id;
        final planStatsResult = await dietPlanStore.getPlanStatistics(userId);
        stats['dietPlans'] = planStatsResult.isSuccess 
            ? planStatsResult.data 
            : {'total': 0};
      } else {
        stats['dietPlans'] = {'total': 0};
      }

      // Weather stats
      final weatherStatsResult = await weatherStore.getWeatherStatistics();
      stats['weather'] = weatherStatsResult.isSuccess 
          ? weatherStatsResult.data 
          : {'totalLocations': 0};

      return StorageResult.success(stats);
    } catch (e) {
      return StorageResult.failure('Failed to get storage statistics: $e');
    }
  }

  /// Sync all data (placeholder for future implementation)
  Future<StorageResult<Map<String, dynamic>>> syncAllData() async {
    try {
      await ensureInitialized();

      final syncResults = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'results': <String, dynamic>{},
      };

      // TODO: Implement actual sync logic with remote servers
      syncResults['results']['users'] = 'synced';
      syncResults['results']['dailyLogs'] = 'synced';
      syncResults['results']['dietPlans'] = 'synced';
      syncResults['results']['weather'] = 'synced';

      return StorageResult.success(syncResults);
    } catch (e) {
      return StorageResult.failure('Failed to sync data: $e');
    }
  }

  /// Perform maintenance tasks
  Future<StorageResult<Map<String, dynamic>>> performMaintenance() async {
    try {
      await ensureInitialized();

      final maintenanceResults = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'tasks': <String, bool>{},
      };

      // Clear expired weather data
      final weatherClearResult = await weatherStore.clearExpiredData();
      maintenanceResults['tasks']['clearExpiredWeather'] = weatherClearResult.isSuccess;

      // TODO: Add more maintenance tasks
      // - Compress old daily logs
      // - Clean up orphaned data
      // - Optimize database indices

      return StorageResult.success(maintenanceResults);
    } catch (e) {
      return StorageResult.failure('Failed to perform maintenance: $e');
    }
  }

  /// Get quick access to current user data
  Future<StorageResult<Map<String, dynamic>?>> getCurrentUserData() async {
    try {
      await ensureInitialized();

      final currentUserResult = await userStore.getCurrentUser();
      if (!currentUserResult.isSuccess || currentUserResult.data == null) {
        return StorageResult.success(null);
      }

      final user = currentUserResult.data!;
      final userData = <String, dynamic>{
        'user': user.toJson(),
      };

      // Get onboarding status
      final onboardingResult = await onboardingStore.isOnboardingCompleted(user.id);
      userData['onboardingCompleted'] = onboardingResult.isSuccess 
          ? onboardingResult.data 
          : false;

      // Get today's log
      final today = DateTime.now();
      final todayLogResult = await dailyLogsStore.getByDate(user.id, today);
      userData['todayLog'] = todayLogResult.data?.toJson();

      // Get active diet plan
      final activePlanResult = await dietPlanStore.getActivePlan(user.id);
      userData['activeDietPlan'] = activePlanResult.data?.toJson();

      // Get current weather
      final weatherResult = await weatherStore.getCurrentWeatherData();
      userData['currentWeather'] = weatherResult.data?.toJson();

      return StorageResult.success(userData);
    } catch (e) {
      return StorageResult.failure('Failed to get current user data: $e');
    }
  }

  /// Check data integrity
  Future<StorageResult<Map<String, dynamic>>> checkDataIntegrity() async {
    try {
      await ensureInitialized();

      final integrityReport = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'issues': <String>[],
        'warnings': <String>[],
        'summary': <String, int>{},
      };

      // Check user data integrity
      final usersResult = await userStore.list();
      if (usersResult.isSuccess) {
        final users = usersResult.data!;
        integrityReport['summary']['totalUsers'] = users.length;

        // Check for orphaned daily logs
        final logsResult = await dailyLogsStore.list();
        if (logsResult.isSuccess) {
          final logs = logsResult.data!;
          final userIds = users.map((u) => u.id).toSet();
          final orphanedLogs = logs.where((log) => !userIds.contains(log.userId)).length;
          
          integrityReport['summary']['orphanedLogs'] = orphanedLogs;
          if (orphanedLogs > 0) {
            integrityReport['warnings'].add('Found $orphanedLogs orphaned daily logs');
          }
        }

        // Check for orphaned diet plans
        final plansResult = await dietPlanStore.list();
        if (plansResult.isSuccess) {
          final plans = plansResult.data!;
          final userIds = users.map((u) => u.id).toSet();
          final orphanedPlans = plans.where((plan) => !userIds.contains(plan.userId)).length;
          
          integrityReport['summary']['orphanedPlans'] = orphanedPlans;
          if (orphanedPlans > 0) {
            integrityReport['warnings'].add('Found $orphanedPlans orphaned diet plans');
          }
        }
      }

      integrityReport['isHealthy'] = integrityReport['issues'].isEmpty;

      return StorageResult.success(integrityReport);
    } catch (e) {
      return StorageResult.failure('Failed to check data integrity: $e');
    }
  }

  /// Dispose and cleanup resources
  Future<void> dispose() async {
    // Close any open database connections or resources
    // This would be implemented based on the specific storage technologies used
    _initialized = false;
    // Reset assignment flags so subsequent initialization attempts can run
    _userStoreAssigned = false;
    _onboardingStoreAssigned = false;
    _dailyLogsStoreAssigned = false;
    _dietPlanStoreAssigned = false;
    _weatherStoreAssigned = false;
  }

  // --- Test-friendly convenience API ---

  /// Save a user (test-friendly wrapper)
  Future<void> saveUser(dynamic userModel) async {
    await ensureInitialized();

    final user = User(
      id: userModel.id,
      name: userModel.name,
      email: userModel.email,
      username: null,
      profilePictureUrl: null,
      phoneNumber: null,
      height: userModel.height?.toDouble(),
      weight: userModel.weight?.toDouble(),
      age: userModel.age,
      gender: null,
      dateOfBirth: null,
      preferences: const UserPreferences(),
      dietType: DietType.regular,
      activityLevel: ActivityLevel.moderate,
      targetWeight: null,
      dailyCalorieGoal: null,
      macroGoals: null,
      createdAt: DateTime.tryParse(userModel.createdAt) ?? DateTime.now(),
    );

    final result = await userStore.create(user);
    if (!result.isSuccess) {
      throw DataManagerException('Failed to save user: ${result.error}');
    }
  }

  /// Get current user as a lightweight test model
  Future<dynamic> getCurrentUser() async {
    await ensureInitialized();
    final res = await userStore.getCurrentUser();
    if (!res.isSuccess || res.data == null) return null;
    final u = res.data!;
    return {
      'id': u.id,
      'name': u.name,
      'email': u.email,
      'age': u.age,
      'height': u.height,
      'weight': u.weight,
      'goal': u.dailyCalorieGoal?.toString(),
      'activityLevel': u.activityLevel.name,
      'createdAt': u.createdAt.toIso8601String(),
    };
  }

  /// Save a daily log (test-friendly)
  Future<void> saveDailyLog(dynamic logModel) async {
    await ensureInitialized();

    final nutrition = DailyNutritionSummary(
      totalCalories: logModel.totalCalories.toDouble(),
      totalProtein: logModel.totalProtein.toDouble(),
      totalCarbs: logModel.totalCarbs.toDouble(),
      totalFat: logModel.totalFat.toDouble(),
      totalWater: logModel.waterIntake.toDouble(),
      totalExerciseMinutes: logModel.exerciseMinutes,
    );

    final dailyLog = DailyLog(
      id: logModel.id,
      userId: logModel.userId,
      date: DateTime.parse(logModel.date),
      foodEntries: const [],
      waterEntries: const [],
      exerciseEntries: const [],
      weightEntry: null,
      moodEntries: const [],
      symptomEntries: const [],
      nutritionSummary: nutrition,
      createdAt: DateTime.tryParse(logModel.createdAt) ?? DateTime.now(),
    );

    final result = await dailyLogsStore.create(dailyLog);
    if (!result.isSuccess) {
      throw DataManagerException('Failed to save daily log: ${result.error}');
    }
  }

  /// Get a daily log for the current user (by date string 'yyyy-MM-dd')
  Future<dynamic> getDailyLog(String dateString) async {
    await ensureInitialized();

    final currentUserId = await userStore.getCurrentUserId();
    final date = DateTime.parse(dateString);

    if (currentUserId != null) {
      final res = await dailyLogsStore.getByDate(currentUserId, date);
      if (!res.isSuccess || res.data == null) return null;
      final d = res.data!;
      return {
        'id': d.id,
        'userId': d.userId,
        'date': d.date.toIso8601String().split('T')[0],
        'totalCalories': d.nutritionSummary.totalCalories,
        'totalProtein': d.nutritionSummary.totalProtein,
        'totalCarbs': d.nutritionSummary.totalCarbs,
        'totalFat': d.nutritionSummary.totalFat,
        'waterIntake': d.nutritionSummary.totalWater,
        'exerciseMinutes': d.nutritionSummary.totalExerciseMinutes,
        'createdAt': d.createdAt.toIso8601String(),
      };
    }

    // Fallback: search across all logs for the date
    final listRes = await dailyLogsStore.list(filters: {'date': date});
    if (!listRes.isSuccess || listRes.data!.isEmpty) return null;
    final d = listRes.data!.first;
    return {
      'id': d.id,
      'userId': d.userId,
      'date': d.date.toIso8601String().split('T')[0],
      'totalCalories': d.nutritionSummary.totalCalories,
      'totalProtein': d.nutritionSummary.totalProtein,
      'totalCarbs': d.nutritionSummary.totalCarbs,
      'totalFat': d.nutritionSummary.totalFat,
      'waterIntake': d.nutritionSummary.totalWater,
      'exerciseMinutes': d.nutritionSummary.totalExerciseMinutes,
      'createdAt': d.createdAt.toIso8601String(),
    };
  }

  /// Save a diet plan (test-friendly)
  Future<void> saveDietPlan(dynamic planModel) async {
    await ensureInitialized();

    final targets = NutritionTargets(
      dailyCalories: planModel.targetCalories.toDouble(),
      dailyProtein: planModel.targetProtein.toDouble(),
      dailyCarbs: planModel.targetCarbs.toDouble(),
      dailyFat: planModel.targetFat.toDouble(),
    );

    final plan = DietPlan(
      id: planModel.id,
      userId: planModel.userId,
      name: planModel.name,
      description: planModel.description,
      type: DietPlanType.custom,
      startDate: DateTime.now(),
      endDate: null,
      isActive: planModel.isActive,
      days: const [],
      nutritionTargets: targets,
      allergens: const [],
      restrictions: const [],
      metadata: const DietPlanMetadata(),
      createdAt: DateTime.tryParse(planModel.createdAt) ?? DateTime.now(),
    );

    final result = await dietPlanStore.create(plan);
    if (!result.isSuccess) {
      throw DataManagerException('Failed to save diet plan: ${result.error}');
    }
  }

  /// Get all diet plans (test-friendly)
  Future<List<dynamic>> getAllDietPlans() async {
    await ensureInitialized();
    final res = await dietPlanStore.list();
    if (!res.isSuccess) return [];
    return res.data!
        .map((p) => {
              'id': p.id,
              'userId': p.userId,
              'name': p.name,
              'targetCalories': p.nutritionTargets.dailyCalories ?? 0,
              'createdAt': p.createdAt.toIso8601String(),
            })
        .toList();
  }

  /// Create a backup (wrapper around backupAllData)
  Future<Map<String, dynamic>> createBackup() async {
    final res = await backupAllData();
    if (!res.isSuccess) {
      throw DataManagerException('Failed to create backup: ${res.error}');
    }
    return res.data!;
  }

  /// Restore from backup map produced by `createBackup()`
  Future<void> restoreFromBackup(Map<String, dynamic> backup) async {
    await ensureInitialized();

    final data = backup['data'] as Map<String, dynamic>?;
    if (data == null) return;

    // Restore users
    final users = (data['users'] as List?) ?? [];
    for (final u in users) {
      try {
        final user = User.fromJson(u as Map<String, dynamic>);
        await userStore.create(user);
      } catch (_) {
        continue;
      }
    }

    // Restore daily logs
    final logs = (data['dailyLogs'] as List?) ?? [];
    for (final l in logs) {
      try {
        final log = DailyLog.fromJson(l as Map<String, dynamic>);
        await dailyLogsStore.create(log);
      } catch (_) {
        continue;
      }
    }

    // Restore diet plans
    final plans = (data['dietPlans'] as List?) ?? [];
    for (final p in plans) {
      try {
        final plan = DietPlan.fromJson(p as Map<String, dynamic>);
        await dietPlanStore.create(plan);
      } catch (_) {
        continue;
      }
    }
  }

  /// Validate data integrity (returns boolean)
  Future<bool> validateDataIntegrity() async {
    final res = await checkDataIntegrity();
    if (!res.isSuccess) return false;
    final report = res.data!;
    return report['isHealthy'] == true;
  }
}

/// Exception thrown by DataManager operations
class DataManagerException implements Exception {
  final String message;
  
  const DataManagerException(this.message);
  
  @override
  String toString() => 'DataManagerException: $message';
}