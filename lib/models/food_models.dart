class FoodItem {
  final String id;
  final String name;
  final double calories;
  final MacroNutrients macros;
  final String portionSize;
  final double quantity;
  final DateTime timestamp;
  final String? imageUrl;
  final bool isEdited;

  FoodItem({
    required this.id,
    required this.name,
    required this.calories,
    required this.macros,
    required this.portionSize,
    this.quantity = 1.0,
    required this.timestamp,
    this.imageUrl,
    this.isEdited = false,
  });

  FoodItem copyWith({
    String? id,
    String? name,
    double? calories,
    MacroNutrients? macros,
    String? portionSize,
    double? quantity,
    DateTime? timestamp,
    String? imageUrl,
    bool? isEdited,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      calories: calories ?? this.calories,
      macros: macros ?? this.macros,
      portionSize: portionSize ?? this.portionSize,
      quantity: quantity ?? this.quantity,
      timestamp: timestamp ?? this.timestamp,
      imageUrl: imageUrl ?? this.imageUrl,
      isEdited: isEdited ?? this.isEdited,
    );
  }

  // Calculate adjusted nutrition based on quantity
  double get adjustedCalories => calories * quantity;
  MacroNutrients get adjustedMacros => macros.multiply(quantity);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'calories': calories,
      'macros': macros.toJson(),
      'portionSize': portionSize,
      'quantity': quantity,
      'timestamp': timestamp.toIso8601String(),
      'imageUrl': imageUrl,
      'isEdited': isEdited,
    };
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'],
      name: json['name'],
      calories: json['calories'].toDouble(),
      macros: MacroNutrients.fromJson(json['macros']),
      portionSize: json['portionSize'],
      quantity: json['quantity'].toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      imageUrl: json['imageUrl'],
      isEdited: json['isEdited'] ?? false,
    );
  }
}

class MacroNutrients {
  final double protein;  // grams
  final double carbs;    // grams
  final double fats;     // grams
  final double fiber;    // grams

  MacroNutrients({
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.fiber,
  });

  MacroNutrients multiply(double factor) {
    return MacroNutrients(
      protein: protein * factor,
      carbs: carbs * factor,
      fats: fats * factor,
      fiber: fiber * factor,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'protein': protein,
      'carbs': carbs,
      'fats': fats,
      'fiber': fiber,
    };
  }

  factory MacroNutrients.fromJson(Map<String, dynamic> json) {
    return MacroNutrients(
      protein: json['protein'].toDouble(),
      carbs: json['carbs'].toDouble(),
      fats: json['fats'].toDouble(),
      fiber: json['fiber'].toDouble(),
    );
  }
}

class FoodRecognitionResult {
  final String foodName;
  final double confidence;
  final double calories;
  final MacroNutrients macros;
  final String detectedPortionSize;
  final String? description;
  final String? imageId;
  
  FoodRecognitionResult({
    required this.foodName,
    required this.confidence,
    required this.calories,
    required this.macros,
    required this.detectedPortionSize,
    this.description,
    this.imageId,
  });
  
  /// Convert recognition result to a FoodItem
  FoodItem toFoodItem({String? imageUrl}) {
    return FoodItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: foodName,
      calories: calories,
      macros: macros,
      portionSize: detectedPortionSize,
      quantity: 1.0,
      timestamp: DateTime.now(),
      imageUrl: imageUrl,
      isEdited: false,
    );
  }
  
  factory FoodRecognitionResult.fromJson(Map<String, dynamic> json) {
    return FoodRecognitionResult(
      foodName: json['foodName'],
      confidence: json['confidence']?.toDouble() ?? 0.0,
      calories: json['calories']?.toDouble() ?? 0.0,
      macros: MacroNutrients.fromJson(json['macros']),
      detectedPortionSize: json['detectedPortionSize'] ?? '100g',
      description: json['description'],
      imageId: json['imageId'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'foodName': foodName,
      'confidence': confidence,
      'calories': calories,
      'macros': macros.toJson(),
      'detectedPortionSize': detectedPortionSize,
      'description': description,
      'imageId': imageId,
    };
  }
}

class DailySummary {
  final DateTime date;
  final double totalCalories;
  final MacroNutrients totalMacros;
  final int foodItemCount;
  final double calorieGoal;
  
  DailySummary({
    required this.date,
    required this.totalCalories,
    required this.totalMacros,
    required this.foodItemCount,
    required this.calorieGoal,
  });
  
  double get calorieProgress => calorieGoal > 0 ? totalCalories / calorieGoal : 0.0;
  double get remainingCalories => calorieGoal - totalCalories;
  bool get goalReached => totalCalories >= calorieGoal;
  bool get goalExceeded => totalCalories > calorieGoal;
  
  factory DailySummary.fromJson(Map<String, dynamic> json) {
    return DailySummary(
      date: DateTime.parse(json['date']),
      totalCalories: json['totalCalories']?.toDouble() ?? 0.0,
      totalMacros: MacroNutrients.fromJson(json['totalMacros']),
      foodItemCount: json['foodItemCount'] ?? 0,
      calorieGoal: json['calorieGoal']?.toDouble() ?? 2000.0,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'totalCalories': totalCalories,
      'totalMacros': totalMacros.toJson(),
      'foodItemCount': foodItemCount,
      'calorieGoal': calorieGoal,
    };
  }
}

enum CaptureSource {
  camera,
  gallery,
}

enum FoodCaptureState {
  initial,
  capturing,
  previewing,
  uploading,
  analyzing,
  results,
  error,
}