import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier;
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import '../models/diet_plan_models.dart';
import '../storage/base_storage.dart';

/// Hive storage for diet plans with fast queries and caching
class DietPlanStore {
  static const String _boxName = 'diet_plans';
  static const String _recipesBoxName = 'recipes';
  static const String _nutritionTargetsBoxName = 'nutrition_targets';
  static const String _activePlanKey = 'active_plan_';

  // Change from 'late' to nullable and add initialization flag
  Box<String>? _box;
  Box<String>? _recipesBox;
  Box<String>? _nutritionTargetsBox;
  bool _isInitialized = false;
  Completer<void>? _initializationCompleter;
  /// Notifier for active plan changes. Consumers (UI) can listen to this to
  /// reload views when a different plan is activated or cleared.
  static final ValueNotifier<String?> activePlanNotifier = ValueNotifier<String?>(null);

  /// Initialize the store (call this before any other operations)
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    // If initialization is already in progress, wait for it
    if (_initializationCompleter != null) {
      await _initializationCompleter!.future;
      return;
    }

    _initializationCompleter = Completer<void>();
    
    try {
      if (!Hive.isBoxOpen(_boxName)) {
        if (kIsWeb) {
          // For web, Hive.init() doesn't require a path
          Hive.init('');
        } else {
          // For mobile platforms, use path_provider
          final appDir = await getApplicationDocumentsDirectory();
          Hive.init(appDir.path);
        }

        _box = await Hive.openBox<String>(_boxName);
        _recipesBox = await Hive.openBox<String>(_recipesBoxName);
        _nutritionTargetsBox =
            await Hive.openBox<String>(_nutritionTargetsBoxName);
      } else {
        _box = Hive.box<String>(_boxName);
        _recipesBox = Hive.box<String>(_recipesBoxName);
        _nutritionTargetsBox = Hive.box<String>(_nutritionTargetsBoxName);
      }
      
      _isInitialized = true;
      _initializationCompleter!.complete();
    } catch (e) {
      _isInitialized = false;
      _initializationCompleter!.completeError(e);
      _initializationCompleter = null;
      rethrow;
    }
  }

  /// Ensure the store is initialized before performing operations
  Future<void> _ensureInitialized() async {
    if (!_isInitialized || _box == null) {
      await initialize();
    }
  }

  Future<StorageResult<DietPlan>> create(DietPlan item) async {
    try {
      await _ensureInitialized();
      final json = jsonEncode(item.toJson());
      await _box!.put(item.id, json);

      // Cache nutrition targets separately for fast access
      await _nutritionTargetsBox!.put(
        '${item.id}_targets',
        jsonEncode(item.nutritionTargets.toJson()),
      );

      // If this is the first plan or marked as active, set it as active
      if (item.isActive) {
        await setActivePlan(item.userId, item.id);
      }

      return StorageResult.success(item);
    } catch (e) {
      return StorageResult.failure('Failed to create diet plan: $e');
    }
  }

  Future<StorageResult<DietPlan?>> read(String id) async {
    try {
      await _ensureInitialized();
      final json = _box!.get(id);
      if (json == null) {
        return StorageResult.success(null);
      }

      final data = jsonDecode(json);
      final dietPlan = DietPlan.fromJson(data);

      return StorageResult.success(dietPlan);
    } catch (e) {
      return StorageResult.failure('Failed to read diet plan: $e');
    }
  }

  Future<StorageResult<DietPlan>> update(DietPlan item) async {
    try {
      await _ensureInitialized();
      final updatedItem = item.copyWith(updatedAt: DateTime.now());
      final json = jsonEncode(updatedItem.toJson());

      await _box!.put(item.id, json);

      // Update cached nutrition targets
      await _nutritionTargetsBox!.put(
        '${item.id}_targets',
        jsonEncode(updatedItem.nutritionTargets.toJson()),
      );

      // Update active plan if this plan is active
      if (updatedItem.isActive) {
        await setActivePlan(updatedItem.userId, updatedItem.id);
      }

      return StorageResult.success(updatedItem);
    } catch (e) {
      return StorageResult.failure('Failed to update diet plan: $e');
    }
  }

  Future<StorageResult<bool>> delete(String id) async {
    try {
      await _ensureInitialized();
      
      // Get the plan to check if it's active
      final planResult = await read(id);
      if (planResult.data != null) {
        final plan = planResult.data!;

        // Clear active plan if this was the active one
        if (plan.isActive) {
          await _box!.delete(_activePlanKey + plan.userId);
        }
      }

      // Delete the plan and related data
      await _box!.delete(id);
      await _nutritionTargetsBox!.delete('${id}_targets');

      return StorageResult.success(true);
    } catch (e) {
      return StorageResult.failure('Failed to delete diet plan: $e');
    }
  }

  Future<StorageResult<List<DietPlan>>> list({
    PaginationParams? pagination,
    Map<String, dynamic>? filters,
  }) async {
    try {
      await _ensureInitialized();
      final plans = <DietPlan>[];

      for (final key in _box!.keys) {
        if (key.toString().startsWith(_activePlanKey)) continue;

        try {
          final json = _box!.get(key);
          if (json != null) {
            final data = jsonDecode(json);
            final plan = DietPlan.fromJson(data);

            // Apply filters
            if (filters != null) {
              if (!_matchesFilters(plan, filters)) {
                continue;
              }
            }

            plans.add(plan);
          }
        } catch (e) {
          // Skip corrupted entries
          continue;
        }
      }

      // Sort by creation date (newest first)
      plans.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Apply pagination
      if (pagination != null) {
        final startIndex = (pagination.page - 1) * pagination.limit;
        final endIndex = startIndex + pagination.limit;

        if (startIndex < plans.length) {
          final endIdx = endIndex > plans.length ? plans.length : endIndex;
          return StorageResult.success(plans.sublist(startIndex, endIdx));
        } else {
          return StorageResult.success([]);
        }
      }

      return StorageResult.success(plans);
    } catch (e) {
      return StorageResult.failure('Failed to list diet plans: $e');
    }
  }

  bool _matchesFilters(DietPlan plan, Map<String, dynamic> filters) {
    if (filters['userId'] != null && plan.userId != filters['userId']) {
      return false;
    }

    if (filters['type'] != null && plan.type.name != filters['type']) {
      return false;
    }

    if (filters['isActive'] != null && plan.isActive != filters['isActive']) {
      return false;
    }

    if (filters['name'] != null) {
      final searchName = filters['name'].toString().toLowerCase();
      if (!plan.name.toLowerCase().contains(searchName)) {
        return false;
      }
    }

    if (filters['allergens'] != null) {
      final searchAllergens = List<String>.from(filters['allergens']);
      if (!searchAllergens
          .every((allergen) => plan.allergens.contains(allergen))) {
        return false;
      }
    }

    return true;
  }

  Future<StorageResult<void>> clear() async {
    try {
      await _ensureInitialized();
      await _box!.clear();
      await _recipesBox!.clear();
      await _nutritionTargetsBox!.clear();

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear diet plan store: $e');
    }
  }

  Future<StorageResult<bool>> exists(String id) async {
    try {
      await _ensureInitialized();
      final exists = _box!.containsKey(id);
      return StorageResult.success(exists);
    } catch (e) {
      return StorageResult.failure('Failed to check diet plan existence: $e');
    }
  }

  /// Set active diet plan for a user
  Future<StorageResult<void>> setActivePlan(
      String userId, String planId) async {
    try {
      await _ensureInitialized();
      
      // First, deactivate all other plans for this user
      final plansResult = await list(filters: {'userId': userId});
      if (plansResult.isSuccess) {
        for (final plan in plansResult.data!) {
          if (plan.id != planId && plan.isActive) {
            final deactivatedPlan = plan.copyWith(isActive: false);
            final json = jsonEncode(deactivatedPlan.toJson());
            await _box!.put(plan.id, json);
          }
        }
      }

      // Set the new active plan
      await _box!.put(_activePlanKey + userId, planId);
      // Notify listeners about the active plan change
      try {
        activePlanNotifier.value = planId;
      } catch (_) {}

      // Update the plan to mark it as active (write directly to avoid recursion)
      final planResult = await read(planId);
      if (planResult.isSuccess && planResult.data != null) {
        final activePlan = planResult.data!.copyWith(isActive: true);
        final activeJson = jsonEncode(activePlan.toJson());
        await _box!.put(activePlan.id, activeJson);
        // Update cached nutrition targets as well
        await _nutritionTargetsBox!.put(
          '${activePlan.id}_targets',
          jsonEncode(activePlan.nutritionTargets.toJson()),
        );
      }

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to set active plan: $e');
    }
  }

  /// Get active diet plan for a user
  Future<StorageResult<DietPlan?>> getActivePlan(String userId) async {
    try {
      await _ensureInitialized();
      final activePlanId = _box!.get(_activePlanKey + userId);
      if (activePlanId == null) {
        // ensure notifier reflects absence
        try { activePlanNotifier.value = null; } catch (_) {}
        return StorageResult.success(null);
      }

      final planResult = await read(activePlanId);
      // Verify the plan is still active
      if (planResult.isSuccess && planResult.data != null) {
        final plan = planResult.data!;
        // If the plan is not active, clear the key and return null
        if (!plan.isActive) {
          await _box!.delete(_activePlanKey + userId);
          return StorageResult.success(null);
        }
        return StorageResult.success(plan);
      }
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to get active plan: $e');
    }
  }

  /// Clear active diet plan for a user
  Future<StorageResult<void>> clearActivePlan(String userId) async {
    try {
      await _ensureInitialized();
      await _box!.delete(_activePlanKey + userId);
      try { activePlanNotifier.value = null; } catch (_) {}
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear active plan: $e');
    }
  }

  /// Get diet plans by type
  Future<StorageResult<List<DietPlan>>> getPlansByType(
      String userId, DietPlanType type) async {
    return await list(filters: {
      'userId': userId,
      'type': type.name,
    });
  }

  /// Search diet plans
  Future<StorageResult<List<DietPlan>>> searchPlans(
      String userId, String query) async {
    return await list(filters: {
      'userId': userId,
      'name': query,
    });
  }

  /// Get nutrition targets for a plan (cached)
  Future<StorageResult<NutritionTargets?>> getNutritionTargets(
      String planId) async {
    try {
      await _ensureInitialized();
      final json = _nutritionTargetsBox!.get('${planId}_targets');
      if (json == null) {
        return StorageResult.success(null);
      }

      final data = jsonDecode(json);
      final targets = NutritionTargets.fromJson(data);

      return StorageResult.success(targets);
    } catch (e) {
      return StorageResult.failure('Failed to get nutrition targets: $e');
    }
  }

  /// Save recipe
  Future<StorageResult<void>> saveRecipe(Recipe recipe) async {
    try {
      await _ensureInitialized();
      final json = jsonEncode(recipe.toJson());
      await _recipesBox!.put(recipe.id, json);

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save recipe: $e');
    }
  }

  /// Get recipe
  Future<StorageResult<Recipe?>> getRecipe(String id) async {
    try {
      await _ensureInitialized();
      final json = _recipesBox!.get(id);
      if (json == null) {
        return StorageResult.success(null);
      }

      final data = jsonDecode(json);
      final recipe = Recipe.fromJson(data);

      return StorageResult.success(recipe);
    } catch (e) {
      return StorageResult.failure('Failed to get recipe: $e');
    }
  }

  /// List recipes
  Future<StorageResult<List<Recipe>>> listRecipes({
    PaginationParams? pagination,
    Map<String, dynamic>? filters,
  }) async {
    try {
      await _ensureInitialized();
      final recipes = <Recipe>[];

      for (final key in _recipesBox!.keys) {
        try {
          final json = _recipesBox!.get(key);
          if (json != null) {
            final data = jsonDecode(json);
            final recipe = Recipe.fromJson(data);

            // Apply filters
            if (filters != null) {
              if (!_matchesRecipeFilters(recipe, filters)) {
                continue;
              }
            }

            recipes.add(recipe);
          }
        } catch (e) {
          // Skip corrupted entries
          continue;
        }
      }

      // Sort by rating and creation date
      recipes.sort((a, b) {
        final ratingComparison = (b.rating ?? 0).compareTo(a.rating ?? 0);
        if (ratingComparison != 0) return ratingComparison;
        return b.createdAt.compareTo(a.createdAt);
      });

      // Apply pagination
      if (pagination != null) {
        final startIndex = (pagination.page - 1) * pagination.limit;
        final endIndex = startIndex + pagination.limit;

        if (startIndex < recipes.length) {
          final endIdx = endIndex > recipes.length ? recipes.length : endIndex;
          return StorageResult.success(recipes.sublist(startIndex, endIdx));
        } else {
          return StorageResult.success([]);
        }
      }

      return StorageResult.success(recipes);
    } catch (e) {
      return StorageResult.failure('Failed to list recipes: $e');
    }
  }

  bool _matchesRecipeFilters(Recipe recipe, Map<String, dynamic> filters) {
    if (filters['name'] != null) {
      final searchName = filters['name'].toString().toLowerCase();
      if (!recipe.name.toLowerCase().contains(searchName)) {
        return false;
      }
    }

    if (filters['difficulty'] != null) {
      if (recipe.difficulty.name != filters['difficulty']) {
        return false;
      }
    }

    if (filters['tags'] != null) {
      final searchTags = List<String>.from(filters['tags']);
      if (!searchTags.every((tag) => recipe.tags.contains(tag))) {
        return false;
      }
    }

    if (filters['maxPrepTime'] != null) {
      final maxPrepTime = filters['maxPrepTime'] as int;
      if (recipe.prepTimeMinutes != null &&
          recipe.prepTimeMinutes! > maxPrepTime) {
        return false;
      }
    }

    return true;
  }

  /// Search recipes
  Future<StorageResult<List<Recipe>>> searchRecipes(
    String query, {
    List<String>? tags,
    RecipeDifficulty? difficulty,
    int? maxPrepTime,
  }) async {
    final filters = <String, dynamic>{
      'name': query,
    };

    if (tags != null) filters['tags'] = tags;
    if (difficulty != null) filters['difficulty'] = difficulty.name;
    if (maxPrepTime != null) filters['maxPrepTime'] = maxPrepTime;

    return await listRecipes(filters: filters);
  }

  /// Delete recipe
  Future<StorageResult<bool>> deleteRecipe(String id) async {
    try {
      await _ensureInitialized();
      await _recipesBox!.delete(id);
      return StorageResult.success(true);
    } catch (e) {
      return StorageResult.failure('Failed to delete recipe: $e');
    }
  }

  /// Get plan statistics
  Future<StorageResult<Map<String, dynamic>>> getPlanStatistics(
      String userId) async {
    try {
      final plansResult = await list(filters: {'userId': userId});

      if (!plansResult.isSuccess) {
        return StorageResult.failure(plansResult.error!);
      }

      final plans = plansResult.data!;

      final stats = {
        'totalPlans': plans.length,
        'activePlans': plans.where((p) => p.isActive).length,
        'plansByType': <String, int>{},
        'averageDuration': 0.0,
      };

      // Count plans by type
      final plansByType = stats['plansByType'] as Map<String, dynamic>;
      for (final plan in plans) {
        final typeName = plan.type.name;
        plansByType[typeName] = (plansByType[typeName] as int?) ?? 0 + 1;
      }

      // Calculate average duration for plans with end dates
      final plansWithEndDate = plans.where((p) => p.endDate != null).toList();
      if (plansWithEndDate.isNotEmpty) {
        final totalDuration = plansWithEndDate
            .map((p) => p.endDate!.difference(p.startDate).inDays)
            .reduce((a, b) => a + b);
        stats['averageDuration'] = totalDuration / plansWithEndDate.length;
      }

      return StorageResult.success(stats);
    } catch (e) {
      return StorageResult.failure('Failed to get plan statistics: $e');
    }
  }

  /// Clone diet plan
  Future<StorageResult<DietPlan>> clonePlan(String planId, String newName,
      {String? newUserId}) async {
    try {
      final originalResult = await read(planId);
      if (!originalResult.isSuccess || originalResult.data == null) {
        return StorageResult.failure('Original plan not found');
      }

      final original = originalResult.data!;
      final clonedPlan = original.copyWith(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: newName,
        userId: newUserId ?? original.userId,
        isActive: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      return await create(clonedPlan);
    } catch (e) {
      return StorageResult.failure('Failed to clone plan: $e');
    }
  }

  /// Export diet plan
  Future<StorageResult<Map<String, dynamic>>> exportPlan(String planId) async {
    try {
      final planResult = await read(planId);
      if (!planResult.isSuccess || planResult.data == null) {
        return StorageResult.failure('Plan not found');
      }

      final plan = planResult.data!;
      final exportData = {
        'plan': plan.toJson(),
        'exportDate': DateTime.now().toIso8601String(),
        'version': '1.0',
      };

      return StorageResult.success(exportData);
    } catch (e) {
      return StorageResult.failure('Failed to export plan: $e');
    }
  }

  /// Dispose method to close boxes (call when app closes)
  Future<void> dispose() async {
    if (_box != null && _box!.isOpen) {
      await _box!.close();
    }
    if (_recipesBox != null && _recipesBox!.isOpen) {
      await _recipesBox!.close();
    }
    if (_nutritionTargetsBox != null && _nutritionTargetsBox!.isOpen) {
      await _nutritionTargetsBox!.close();
    }
    
    _isInitialized = false;
    _initializationCompleter = null;
  }
}