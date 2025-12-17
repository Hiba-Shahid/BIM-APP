import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Diet Plan model for Supabase
class DietPlan {
  final String id;
  final String userId;
  final String name;
  final String description;
  final String planType;
  final String goal;
  final int durationDays;
  final int targetCalories;
  final Map<String, dynamic> macroTargets;
  final List<Map<String, dynamic>> dailyPlans;
  final String status;
  final bool isFavorite;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  DietPlan({
    required this.id,
    required this.userId,
    required this.name,
    required this.description,
    required this.planType,
    required this.goal,
    required this.durationDays,
    required this.targetCalories,
    required this.macroTargets,
    required this.dailyPlans,
    this.status = 'active',
    this.isFavorite = false,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DietPlan.fromJson(Map<String, dynamic> json) {
    return DietPlan(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      planType: json['plan_type'] as String,
      goal: json['goal'] as String,
      durationDays: json['duration_days'] as int,
      targetCalories: json['target_calories'] as int,
      macroTargets: Map<String, dynamic>.from(json['macro_targets'] ?? {}),
      dailyPlans: List<Map<String, dynamic>>.from(json['daily_plans'] ?? []),
      status: json['status'] as String? ?? 'active',
      isFavorite: json['is_favorite'] as bool? ?? false,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'description': description,
      'plan_type': planType,
      'goal': goal,
      'duration_days': durationDays,
      'target_calories': targetCalories,
      'macro_targets': macroTargets,
      'daily_plans': dailyPlans,
      'status': status,
      'is_favorite': isFavorite,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

/// Diet Plans Service using Supabase
/// Replaces the old Firestore implementation
class SupabaseDietPlansService {
  static const String _tableName = 'diet_plans';

  /// Get diet plans table reference
  static SupabaseQueryBuilder get _table => supabase.from(_tableName);

  /// Create a new diet plan
  static Future<DietPlan?> createDietPlan({
    required String name,
    required String description,
    required String planType,
    required String goal,
    required int durationDays,
    required int targetCalories,
    required Map<String, dynamic> macroTargets,
    required List<Map<String, dynamic>> dailyPlans,
    String? notes,
  }) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final now = DateTime.now();
      final planData = {
        'user_id': user.id,
        'name': name,
        'description': description,
        'plan_type': planType,
        'goal': goal,
        'duration_days': durationDays,
        'target_calories': targetCalories,
        'macro_targets': macroTargets,
        'daily_plans': dailyPlans,
        'status': 'active',
        'is_favorite': false,
        'notes': notes,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      final response = await _table.insert(planData).select().single();

      if (kDebugMode) {
        print('✅ Diet plan created successfully: ${response['id']}');
      }

      return DietPlan.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating diet plan: $e');
      }
      return null;
    }
  }

  /// Get all diet plans for current user
  static Future<List<DietPlan>> getUserDietPlans({
    String status = 'active',
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return [];
      }

      // Build the query step by step
      var query = _table.select().eq('user_id', user.id);

      if (status != 'all') {
        query = query.eq('status', status);
      }

      // Apply ordering and limit
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      final plans =
          (response as List).map((json) => DietPlan.fromJson(json)).toList();

      if (kDebugMode) {
        print('✅ Retrieved ${plans.length} diet plans');
      }

      return plans;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting user diet plans: $e');
      }
      return [];
    }
  }

  /// Get a specific diet plan by ID
  static Future<DietPlan?> getDietPlan(String planId) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return null;
      }

      final response = await _table
          .select()
          .eq('id', planId)
          .eq('user_id', user.id)
          .single();

      if (kDebugMode) {
        print('✅ Retrieved diet plan: $planId');
      }

      return DietPlan.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting diet plan: $e');
      }
      return null;
    }
  }

  /// Update a diet plan
  static Future<DietPlan?> updateDietPlan(
    String planId,
    Map<String, dynamic> updates,
  ) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return null;
      }

      updates['updated_at'] = DateTime.now().toIso8601String();

      final response = await _table
          .update(updates)
          .eq('id', planId)
          .eq('user_id', user.id)
          .select()
          .single();

      if (kDebugMode) {
        print('✅ Diet plan updated: $planId');
      }

      return DietPlan.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating diet plan: $e');
      }
      return null;
    }
  }

  /// Delete a diet plan
  static Future<bool> deleteDietPlan(String planId) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return false;
      }

      await _table.delete().eq('id', planId).eq('user_id', user.id);

      if (kDebugMode) {
        print('✅ Diet plan deleted: $planId');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting diet plan: $e');
      }
      return false;
    }
  }

  /// Toggle favorite status of a diet plan
  static Future<DietPlan?> toggleFavorite(String planId) async {
    try {
      final plan = await getDietPlan(planId);
      if (plan == null) return null;

      return await updateDietPlan(planId, {
        'is_favorite': !plan.isFavorite,
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error toggling favorite: $e');
      }
      return null;
    }
  }

  /// Search diet plans
  static Future<List<DietPlan>> searchDietPlans(String query) async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return [];
      }

      final response = await _table
          .select()
          .eq('user_id', user.id)
          .or('name.ilike.%$query%,description.ilike.%$query%')
          .order('created_at', ascending: false);

      final plans =
          (response as List).map((json) => DietPlan.fromJson(json)).toList();

      if (kDebugMode) {
        print('✅ Found ${plans.length} diet plans matching "$query"');
      }

      return plans;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error searching diet plans: $e');
      }
      return [];
    }
  }

  /// Get favorite diet plans
  static Future<List<DietPlan>> getFavoriteDietPlans() async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return [];
      }

      final response = await _table
          .select()
          .eq('user_id', user.id)
          .eq('is_favorite', true)
          .order('created_at', ascending: false);

      final plans =
          (response as List).map((json) => DietPlan.fromJson(json)).toList();

      if (kDebugMode) {
        print('✅ Retrieved ${plans.length} favorite diet plans');
      }

      return plans;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting favorite diet plans: $e');
      }
      return [];
    }
  }

  /// Get diet plans statistics
  static Future<Map<String, dynamic>> getDietPlansStats() async {
    try {
      final user = SupabaseConfig.currentUser;
      if (user == null) {
        return {};
      }

      final allPlans = await _table.select('status').eq('user_id', user.id);

      final stats = <String, dynamic>{};
      stats['total'] = allPlans.length;
      stats['active'] = allPlans.where((p) => p['status'] == 'active').length;
      stats['completed'] =
          allPlans.where((p) => p['status'] == 'completed').length;
      stats['draft'] = allPlans.where((p) => p['status'] == 'draft').length;

      return stats;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting diet plans stats: $e');
      }
      return {};
    }
  }

  /// Update plan status (active, completed, draft)
  static Future<DietPlan?> updatePlanStatus(
      String planId, String status) async {
    return await updateDietPlan(planId, {'status': status});
  }

  /// Mark plan as completed
  static Future<DietPlan?> completePlan(String planId) async {
    return await updatePlanStatus(planId, 'completed');
  }

  /// Reactivate a plan
  static Future<DietPlan?> reactivatePlan(String planId) async {
    return await updatePlanStatus(planId, 'active');
  }
}

/// Global diet plans service instance
final dietPlansService = SupabaseDietPlansService();
