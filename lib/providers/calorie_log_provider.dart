import 'package:flutter/foundation.dart';
import '../models/food_models.dart';
import '../services/calorie_log_service.dart';

class CalorieLogProvider extends ChangeNotifier {
  final CalorieLogService _logService = CalorieLogService();
  
  // State
  List<FoodItem> _dailyLog = [];
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  DailySummary? _dailySummary;
  
  // Getters
  List<FoodItem> get dailyLog => _dailyLog;
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;
  DailySummary get dailySummary => _dailySummary ?? _createEmptyDailySummary();
  
  /// Load log for today
  Future<void> loadTodayLog() async {
    await selectDate(DateTime.now());
  }
  
  /// Select a specific date and load its log
  Future<void> selectDate(DateTime date) async {
    _selectedDate = DateTime(date.year, date.month, date.day);
    await _loadLogForDate(_selectedDate);
  }
  
  /// Add a new food item to the log
  Future<void> addFood(FoodItem foodItem) async {
    try {
      await _logService.addFoodToLog(foodItem);
      await _loadLogForDate(_selectedDate);
    } catch (e) {
      // Handle error
      rethrow;
    }
  }
  
  /// Update an existing food item
  Future<void> updateFood(FoodItem updatedFood) async {
    try {
      await _logService.updateFoodInLog(updatedFood);
      await _loadLogForDate(_selectedDate);
    } catch (e) {
      // Handle error
      rethrow;
    }
  }
  
  /// Remove a food item from the log
  Future<void> removeFood(String foodId) async {
    try {
      await _logService.removeFoodFromLog(foodId);
      await _loadLogForDate(_selectedDate);
    } catch (e) {
      // Handle error
      rethrow;
    }
  }
  
  /// Get total calories for today
  Future<double> getTodayCalories() async {
    return await _logService.getTotalCaloriesConsumed(DateTime.now());
  }
  
  /// Get total macros for today
  Future<MacroNutrients> getTodayMacros() async {
    return await _logService.getTotalMacrosConsumed(DateTime.now());
  }
  
  /// Set daily calorie goal
  Future<void> setCalorieGoal(int goal) async {
    await _logService.setDailyCalorieGoal(goal);
    await _loadLogForDate(_selectedDate); // Refresh to update summary
  }
  
  /// Get weekly summary
  Future<Map<DateTime, double>> getWeeklySummary() async {
    return await _logService.getWeeklySummary();
  }
  
  // Private methods
  Future<void> _loadLogForDate(DateTime date) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final [log, totalCalories, totalMacros, goal] = await Future.wait([
        _logService.getDailyLog(date),
        _logService.getTotalCaloriesConsumed(date),
        _logService.getTotalMacrosConsumed(date),
        _logService.getDailyCalorieGoal(),
      ]);
      
      _dailyLog = log as List<FoodItem>;
      _dailySummary = DailySummary(
        date: date,
        totalCalories: totalCalories as double,
        totalMacros: totalMacros as MacroNutrients,
        foodItemCount: _dailyLog.length,
        calorieGoal: (goal as int).toDouble(),
      );
    } catch (e) {
      // Handle error - set empty state
      _dailyLog = [];
      _dailySummary = _createEmptyDailySummary();
    }
    
    _isLoading = false;
    notifyListeners();
  }
  
  DailySummary _createEmptyDailySummary() {
    return DailySummary(
      date: _selectedDate,
      totalCalories: 0.0,
      totalMacros: MacroNutrients(
        protein: 0.0,
        carbs: 0.0,
        fats: 0.0,
        fiber: 0.0,
      ),
      foodItemCount: 0,
      calorieGoal: 2000.0,
    );
  }
}