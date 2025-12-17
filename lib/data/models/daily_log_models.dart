import '../storage/base_storage.dart';

/// Daily nutrition log
class DailyLog extends SyncableItem {
  @override
  final String id;
  final String userId;
  final DateTime date;
  final List<FoodEntry> foodEntries;
  final List<WaterEntry> waterEntries;
  final List<ExerciseEntry> exerciseEntries;
  final WeightEntry? weightEntry;
  final List<MoodEntry> moodEntries;
  final List<SymptomEntry> symptomEntries;
  final DailyNutritionSummary nutritionSummary;
  @override
  final DateTime updatedAt;
  final DateTime createdAt;
  @override
  final SyncStatus syncStatus;
  final Map<String, dynamic>? metadata;

  DailyLog({
    required this.id,
    required this.userId,
    required this.date,
    this.foodEntries = const [],
    this.waterEntries = const [],
    this.exerciseEntries = const [],
    this.weightEntry,
    this.moodEntries = const [],
    this.symptomEntries = const [],
    required this.nutritionSummary,
    DateTime? updatedAt,
    DateTime? createdAt,
    this.syncStatus = SyncStatus.synced,
    this.metadata,
  }) : updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  DailyLog copyWith({
    String? id,
    String? userId,
    DateTime? date,
    List<FoodEntry>? foodEntries,
    List<WaterEntry>? waterEntries,
    List<ExerciseEntry>? exerciseEntries,
    WeightEntry? weightEntry,
    List<MoodEntry>? moodEntries,
    List<SymptomEntry>? symptomEntries,
    DailyNutritionSummary? nutritionSummary,
    DateTime? updatedAt,
    DateTime? createdAt,
    SyncStatus? syncStatus,
    Map<String, dynamic>? metadata,
  }) {
    return DailyLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      foodEntries: foodEntries ?? this.foodEntries,
      waterEntries: waterEntries ?? this.waterEntries,
      exerciseEntries: exerciseEntries ?? this.exerciseEntries,
      weightEntry: weightEntry ?? this.weightEntry,
      moodEntries: moodEntries ?? this.moodEntries,
      symptomEntries: symptomEntries ?? this.symptomEntries,
      nutritionSummary: nutritionSummary ?? this.nutritionSummary,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'date': date.toIso8601String(),
      'foodEntries': foodEntries.map((e) => e.toJson()).toList(),
      'waterEntries': waterEntries.map((e) => e.toJson()).toList(),
      'exerciseEntries': exerciseEntries.map((e) => e.toJson()).toList(),
      'weightEntry': weightEntry?.toJson(),
      'moodEntries': moodEntries.map((e) => e.toJson()).toList(),
      'symptomEntries': symptomEntries.map((e) => e.toJson()).toList(),
      'nutritionSummary': nutritionSummary.toJson(),
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'syncStatus': syncStatus.name,
      'metadata': metadata,
    };
  }

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    return DailyLog(
      id: json['id'],
      userId: json['userId'],
      date: DateTime.parse(json['date']),
      foodEntries: (json['foodEntries'] as List?)
          ?.map((e) => FoodEntry.fromJson(e))
          .toList() ?? [],
      waterEntries: (json['waterEntries'] as List?)
          ?.map((e) => WaterEntry.fromJson(e))
          .toList() ?? [],
      exerciseEntries: (json['exerciseEntries'] as List?)
          ?.map((e) => ExerciseEntry.fromJson(e))
          .toList() ?? [],
      weightEntry: json['weightEntry'] != null
          ? WeightEntry.fromJson(json['weightEntry'])
          : null,
      moodEntries: (json['moodEntries'] as List?)
          ?.map((e) => MoodEntry.fromJson(e))
          .toList() ?? [],
      symptomEntries: (json['symptomEntries'] as List?)
          ?.map((e) => SymptomEntry.fromJson(e))
          .toList() ?? [],
      nutritionSummary: DailyNutritionSummary.fromJson(json['nutritionSummary']),
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
      syncStatus: SyncStatus.values.byName(json['syncStatus'] ?? 'synced'),
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }

  @override
  DailyLog updateSyncStatus(SyncStatus status) {
    return copyWith(syncStatus: status);
  }
}

/// Food entry with nutrition information
class FoodEntry {
  final String id;
  final String foodId;
  final String foodName;
  final String? brandName;
  final double quantity;
  final String unit;
  final MealType mealType;
  final DateTime timestamp;
  final NutritionInfo nutrition;
  final String? imageUrl;
  final String? notes;
  final Map<String, dynamic>? metadata;

  const FoodEntry({
    required this.id,
    required this.foodId,
    required this.foodName,
    this.brandName,
    required this.quantity,
    required this.unit,
    required this.mealType,
    required this.timestamp,
    required this.nutrition,
    this.imageUrl,
    this.notes,
    this.metadata,
  });

  FoodEntry copyWith({
    String? id,
    String? foodId,
    String? foodName,
    String? brandName,
    double? quantity,
    String? unit,
    MealType? mealType,
    DateTime? timestamp,
    NutritionInfo? nutrition,
    String? imageUrl,
    String? notes,
    Map<String, dynamic>? metadata,
  }) {
    return FoodEntry(
      id: id ?? this.id,
      foodId: foodId ?? this.foodId,
      foodName: foodName ?? this.foodName,
      brandName: brandName ?? this.brandName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      mealType: mealType ?? this.mealType,
      timestamp: timestamp ?? this.timestamp,
      nutrition: nutrition ?? this.nutrition,
      imageUrl: imageUrl ?? this.imageUrl,
      notes: notes ?? this.notes,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'foodId': foodId,
      'foodName': foodName,
      'brandName': brandName,
      'quantity': quantity,
      'unit': unit,
      'mealType': mealType.name,
      'timestamp': timestamp.toIso8601String(),
      'nutrition': nutrition.toJson(),
      'imageUrl': imageUrl,
      'notes': notes,
      'metadata': metadata,
    };
  }

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      id: json['id'],
      foodId: json['foodId'],
      foodName: json['foodName'],
      brandName: json['brandName'],
      quantity: json['quantity'].toDouble(),
      unit: json['unit'],
      mealType: MealType.values.byName(json['mealType']),
      timestamp: DateTime.parse(json['timestamp']),
      nutrition: NutritionInfo.fromJson(json['nutrition']),
      imageUrl: json['imageUrl'],
      notes: json['notes'],
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }
}

/// Water intake entry
class WaterEntry {
  final String id;
  final double amount; // in ml
  final DateTime timestamp;
  final String? container; // glass, bottle, cup
  final String? notes;

  const WaterEntry({
    required this.id,
    required this.amount,
    required this.timestamp,
    this.container,
    this.notes,
  });

  WaterEntry copyWith({
    String? id,
    double? amount,
    DateTime? timestamp,
    String? container,
    String? notes,
  }) {
    return WaterEntry(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      timestamp: timestamp ?? this.timestamp,
      container: container ?? this.container,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
      'container': container,
      'notes': notes,
    };
  }

  factory WaterEntry.fromJson(Map<String, dynamic> json) {
    return WaterEntry(
      id: json['id'],
      amount: json['amount'].toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      container: json['container'],
      notes: json['notes'],
    );
  }
}

/// Exercise entry
class ExerciseEntry {
  final String id;
  final String name;
  final ExerciseType type;
  final int durationMinutes;
  final double? caloriesBurned;
  final double? intensity; // 1-10 scale
  final DateTime timestamp;
  final String? notes;
  final Map<String, dynamic>? metadata;

  const ExerciseEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.durationMinutes,
    this.caloriesBurned,
    this.intensity,
    required this.timestamp,
    this.notes,
    this.metadata,
  });

  ExerciseEntry copyWith({
    String? id,
    String? name,
    ExerciseType? type,
    int? durationMinutes,
    double? caloriesBurned,
    double? intensity,
    DateTime? timestamp,
    String? notes,
    Map<String, dynamic>? metadata,
  }) {
    return ExerciseEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
      intensity: intensity ?? this.intensity,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'durationMinutes': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'intensity': intensity,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
      'metadata': metadata,
    };
  }

  factory ExerciseEntry.fromJson(Map<String, dynamic> json) {
    return ExerciseEntry(
      id: json['id'],
      name: json['name'],
      type: ExerciseType.values.byName(json['type']),
      durationMinutes: json['durationMinutes'],
      caloriesBurned: json['caloriesBurned']?.toDouble(),
      intensity: json['intensity']?.toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      notes: json['notes'],
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }
}

/// Weight entry
class WeightEntry {
  final String id;
  final double weight; // in kg
  final DateTime timestamp;
  final String? notes;

  const WeightEntry({
    required this.id,
    required this.weight,
    required this.timestamp,
    this.notes,
  });

  WeightEntry copyWith({
    String? id,
    double? weight,
    DateTime? timestamp,
    String? notes,
  }) {
    return WeightEntry(
      id: id ?? this.id,
      weight: weight ?? this.weight,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'weight': weight,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
    };
  }

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    return WeightEntry(
      id: json['id'],
      weight: json['weight'].toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      notes: json['notes'],
    );
  }
}

/// Mood tracking entry
class MoodEntry {
  final String id;
  final MoodLevel level;
  final List<String> emotions;
  final DateTime timestamp;
  final String? notes;
  final List<String>? triggers;

  const MoodEntry({
    required this.id,
    required this.level,
    this.emotions = const [],
    required this.timestamp,
    this.notes,
    this.triggers,
  });

  MoodEntry copyWith({
    String? id,
    MoodLevel? level,
    List<String>? emotions,
    DateTime? timestamp,
    String? notes,
    List<String>? triggers,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      level: level ?? this.level,
      emotions: emotions ?? this.emotions,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
      triggers: triggers ?? this.triggers,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level': level.name,
      'emotions': emotions,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
      'triggers': triggers,
    };
  }

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'],
      level: MoodLevel.values.byName(json['level']),
      emotions: List<String>.from(json['emotions'] ?? []),
      timestamp: DateTime.parse(json['timestamp']),
      notes: json['notes'],
      triggers: json['triggers'] != null
          ? List<String>.from(json['triggers'])
          : null,
    );
  }
}

/// Symptom tracking entry
class SymptomEntry {
  final String id;
  final String name;
  final int severity; // 1-10 scale
  final DateTime timestamp;
  final String? notes;
  final List<String>? possibleCauses;

  const SymptomEntry({
    required this.id,
    required this.name,
    required this.severity,
    required this.timestamp,
    this.notes,
    this.possibleCauses,
  });

  SymptomEntry copyWith({
    String? id,
    String? name,
    int? severity,
    DateTime? timestamp,
    String? notes,
    List<String>? possibleCauses,
  }) {
    return SymptomEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      severity: severity ?? this.severity,
      timestamp: timestamp ?? this.timestamp,
      notes: notes ?? this.notes,
      possibleCauses: possibleCauses ?? this.possibleCauses,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'severity': severity,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
      'possibleCauses': possibleCauses,
    };
  }

  factory SymptomEntry.fromJson(Map<String, dynamic> json) {
    return SymptomEntry(
      id: json['id'],
      name: json['name'],
      severity: json['severity'],
      timestamp: DateTime.parse(json['timestamp']),
      notes: json['notes'],
      possibleCauses: json['possibleCauses'] != null
          ? List<String>.from(json['possibleCauses'])
          : null,
    );
  }
}

/// Nutrition information
class NutritionInfo {
  final double calories;
  final double protein; // grams
  final double carbs; // grams
  final double fat; // grams
  final double fiber; // grams
  final double sugar; // grams
  final double sodium; // mg
  final Map<String, double>? vitamins; // vitamin name -> amount
  final Map<String, double>? minerals; // mineral name -> amount

  const NutritionInfo({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fiber = 0,
    this.sugar = 0,
    this.sodium = 0,
    this.vitamins,
    this.minerals,
  });

  NutritionInfo copyWith({
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? sugar,
    double? sodium,
    Map<String, double>? vitamins,
    Map<String, double>? minerals,
  }) {
    return NutritionInfo(
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      sugar: sugar ?? this.sugar,
      sodium: sodium ?? this.sodium,
      vitamins: vitamins ?? this.vitamins,
      minerals: minerals ?? this.minerals,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'sugar': sugar,
      'sodium': sodium,
      'vitamins': vitamins,
      'minerals': minerals,
    };
  }

  factory NutritionInfo.fromJson(Map<String, dynamic> json) {
    return NutritionInfo(
      calories: json['calories'].toDouble(),
      protein: json['protein'].toDouble(),
      carbs: json['carbs'].toDouble(),
      fat: json['fat'].toDouble(),
      fiber: json['fiber']?.toDouble() ?? 0,
      sugar: json['sugar']?.toDouble() ?? 0,
      sodium: json['sodium']?.toDouble() ?? 0,
      vitamins: json['vitamins'] != null
          ? Map<String, double>.from(json['vitamins'])
          : null,
      minerals: json['minerals'] != null
          ? Map<String, double>.from(json['minerals'])
          : null,
    );
  }
}

/// Daily nutrition summary
class DailyNutritionSummary {
  final double totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final double totalFiber;
  final double totalSugar;
  final double totalSodium;
  final double totalWater;
  final int totalExerciseMinutes;
  final double? totalCaloriesBurned;

  const DailyNutritionSummary({
    this.totalCalories = 0,
    this.totalProtein = 0,
    this.totalCarbs = 0,
    this.totalFat = 0,
    this.totalFiber = 0,
    this.totalSugar = 0,
    this.totalSodium = 0,
    this.totalWater = 0,
    this.totalExerciseMinutes = 0,
    this.totalCaloriesBurned,
  });

  DailyNutritionSummary copyWith({
    double? totalCalories,
    double? totalProtein,
    double? totalCarbs,
    double? totalFat,
    double? totalFiber,
    double? totalSugar,
    double? totalSodium,
    double? totalWater,
    int? totalExerciseMinutes,
    double? totalCaloriesBurned,
  }) {
    return DailyNutritionSummary(
      totalCalories: totalCalories ?? this.totalCalories,
      totalProtein: totalProtein ?? this.totalProtein,
      totalCarbs: totalCarbs ?? this.totalCarbs,
      totalFat: totalFat ?? this.totalFat,
      totalFiber: totalFiber ?? this.totalFiber,
      totalSugar: totalSugar ?? this.totalSugar,
      totalSodium: totalSodium ?? this.totalSodium,
      totalWater: totalWater ?? this.totalWater,
      totalExerciseMinutes: totalExerciseMinutes ?? this.totalExerciseMinutes,
      totalCaloriesBurned: totalCaloriesBurned ?? this.totalCaloriesBurned,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
      'totalFiber': totalFiber,
      'totalSugar': totalSugar,
      'totalSodium': totalSodium,
      'totalWater': totalWater,
      'totalExerciseMinutes': totalExerciseMinutes,
      'totalCaloriesBurned': totalCaloriesBurned,
    };
  }

  factory DailyNutritionSummary.fromJson(Map<String, dynamic> json) {
    return DailyNutritionSummary(
      totalCalories: json['totalCalories']?.toDouble() ?? 0,
      totalProtein: json['totalProtein']?.toDouble() ?? 0,
      totalCarbs: json['totalCarbs']?.toDouble() ?? 0,
      totalFat: json['totalFat']?.toDouble() ?? 0,
      totalFiber: json['totalFiber']?.toDouble() ?? 0,
      totalSugar: json['totalSugar']?.toDouble() ?? 0,
      totalSodium: json['totalSodium']?.toDouble() ?? 0,
      totalWater: json['totalWater']?.toDouble() ?? 0,
      totalExerciseMinutes: json['totalExerciseMinutes'] ?? 0,
      totalCaloriesBurned: json['totalCaloriesBurned']?.toDouble(),
    );
  }
}

/// Enums for daily log data
enum MealType { breakfast, lunch, dinner, snack }

enum ExerciseType { 
  cardio, 
  strength, 
  flexibility, 
  sports, 
  walking, 
  running, 
  cycling, 
  swimming, 
  yoga, 
  other 
}

enum MoodLevel { 
  veryLow, 
  low, 
  neutral, 
  good, 
  excellent 
}