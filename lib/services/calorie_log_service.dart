import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_models.dart';

class CalorieLogService {
  static const String _dailyLogKey = 'daily_calorie_log';
  static const String _goalKey = 'daily_calorie_goal';
  
  /// Add a food item to today's log
  Future<void> addFoodToLog(FoodItem foodItem) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayKey();
    
    // Get existing log for today
    final existingLog = await getDailyLog(DateTime.now());
    
    // Add new food item
    final updatedLog = [...existingLog, foodItem];
    
    // Save updated log
    final logJson = updatedLog.map((item) => item.toJson()).toList();
    await prefs.setString('${_dailyLogKey}_$today', json.encode(logJson));
  }
  
  /// Update an existing food item in the log
  Future<void> updateFoodInLog(FoodItem updatedFoodItem) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayKey();
    
    // Get existing log for today
    final existingLog = await getDailyLog(DateTime.now());
    
    // Find and update the food item
    final updatedLog = existingLog.map((item) {
      if (item.id == updatedFoodItem.id) {
        return updatedFoodItem.copyWith(isEdited: true);
      }
      return item;
    }).toList();
    
    // Save updated log
    final logJson = updatedLog.map((item) => item.toJson()).toList();
    await prefs.setString('${_dailyLogKey}_$today', json.encode(logJson));
  }
  
  /// Remove a food item from the log
  Future<void> removeFoodFromLog(String foodId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayKey();
    
    // Get existing log for today
    final existingLog = await getDailyLog(DateTime.now());
    
    // Remove the food item
    final updatedLog = existingLog.where((item) => item.id != foodId).toList();
    
    // Save updated log
    final logJson = updatedLog.map((item) => item.toJson()).toList();
    await prefs.setString('${_dailyLogKey}_$today', json.encode(logJson));
  }
  
  /// Get daily log for a specific date
  Future<List<FoodItem>> getDailyLog(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = _getDateKey(date);
    
    final logJson = prefs.getString('${_dailyLogKey}_$dateKey');
    if (logJson == null) {
      return [];
    }
    
    try {
      final List<dynamic> decoded = json.decode(logJson);
      return decoded.map((item) => FoodItem.fromJson(item)).toList();
    } catch (e) {
      // If there's an error parsing, return empty list and clear corrupted data
      await prefs.remove('${_dailyLogKey}_$dateKey');
      return [];
    }
  }
  
  /// Get total calories consumed today
  Future<double> getTotalCaloriesConsumed([DateTime? date]) async {
    final targetDate = date ?? DateTime.now();
    final dailyLog = await getDailyLog(targetDate);
    
    return dailyLog.fold<double>(
      0.0,
      (total, item) => total + item.adjustedCalories,
    );
  }
  
  /// Get total macros consumed today
  Future<MacroNutrients> getTotalMacrosConsumed([DateTime? date]) async {
    final targetDate = date ?? DateTime.now();
    final dailyLog = await getDailyLog(targetDate);
    
    double totalProtein = 0.0;
    double totalCarbs = 0.0;
    double totalFats = 0.0;
    double totalFiber = 0.0;
    
    for (final item in dailyLog) {
      final adjustedMacros = item.adjustedMacros;
      totalProtein += adjustedMacros.protein;
      totalCarbs += adjustedMacros.carbs;
      totalFats += adjustedMacros.fats;
      totalFiber += adjustedMacros.fiber;
    }
    
    return MacroNutrients(
      protein: totalProtein,
      carbs: totalCarbs,
      fats: totalFats,
      fiber: totalFiber,
    );
  }
  
  /// Set daily calorie goal
  Future<void> setDailyCalorieGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_goalKey, goal);
  }
  
  /// Get daily calorie goal
  Future<int> getDailyCalorieGoal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_goalKey) ?? 2000; // Default to 2000 calories
  }
  
  /// Get weekly summary
  Future<Map<DateTime, double>> getWeeklySummary() async {
    final summary = <DateTime, double>{};
    final today = DateTime.now();
    
    for (int i = 0; i < 7; i++) {
      final date = today.subtract(Duration(days: i));
      final calories = await getTotalCaloriesConsumed(date);
      summary[date] = calories;
    }
    
    return summary;
  }
  
  /// Clear all log data (for testing/reset purposes)
  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    
    for (final key in keys) {
      if (key.startsWith(_dailyLogKey)) {
        await prefs.remove(key);
      }
    }
  }
  
  String _getTodayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
  
  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}