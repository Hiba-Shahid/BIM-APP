import '../storage/base_storage.dart';

/// Diet plan with meals and nutrition targets
class DietPlan extends SyncableItem {
  @override
  final String id;
  final String userId;
  final String name;
  final String? description;
  final DietPlanType type;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;
  final bool isAiGenerated; // Add this field
  final List<DietPlanDay> days;
  final NutritionTargets nutritionTargets;
  final List<String> allergens;
  final List<String> restrictions;
  final DietPlanMetadata metadata;
  @override
  final DateTime updatedAt;
  final DateTime createdAt;
  @override
  final SyncStatus syncStatus;

  DietPlan({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    required this.type,
    required this.startDate,
    this.endDate,
    this.isActive = false,
    this.isAiGenerated = false, // Default to false
    this.days = const [],
    required this.nutritionTargets,
    this.allergens = const [],
    this.restrictions = const [],
    required this.metadata,
    DateTime? updatedAt,
    DateTime? createdAt,
    this.syncStatus = SyncStatus.synced,
  }) : updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  DietPlan copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    DietPlanType? type,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    bool? isAiGenerated, // Add this
    List<DietPlanDay>? days,
    NutritionTargets? nutritionTargets,
    List<String>? allergens,
    List<String>? restrictions,
    DietPlanMetadata? metadata,
    DateTime? updatedAt,
    DateTime? createdAt,
    SyncStatus? syncStatus,
  }) {
    return DietPlan(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated, // Add this
      days: days ?? this.days,
      nutritionTargets: nutritionTargets ?? this.nutritionTargets,
      allergens: allergens ?? this.allergens,
      restrictions: restrictions ?? this.restrictions,
      metadata: metadata ?? this.metadata,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'description': description,
      'type': type.name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
      'isAiGenerated': isAiGenerated, // Add this
      'days': days.map((d) => d.toJson()).toList(),
      'nutritionTargets': nutritionTargets.toJson(),
      'allergens': allergens,
      'restrictions': restrictions,
      'metadata': metadata.toJson(),
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory DietPlan.fromJson(Map<String, dynamic> json) {
    return DietPlan(
      id: json['id'],
      userId: json['userId'],
      name: json['name'],
      description: json['description'],
      type: DietPlanType.values.byName(json['type']),
      startDate: DateTime.parse(json['startDate']),
      endDate: json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
      isActive: json['isActive'] ?? false,
      isAiGenerated: json['isAiGenerated'] ?? false, // Add this
      days: (json['days'] as List?)
          ?.map((d) => DietPlanDay.fromJson(d))
          .toList() ?? [],
      nutritionTargets: NutritionTargets.fromJson(json['nutritionTargets']),
      allergens: List<String>.from(json['allergens'] ?? []),
      restrictions: List<String>.from(json['restrictions'] ?? []),
      metadata: DietPlanMetadata.fromJson(json['metadata']),
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
      syncStatus: SyncStatus.values.byName(json['syncStatus'] ?? 'synced'),
    );
  }

  @override
  DietPlan updateSyncStatus(SyncStatus status) {
    return copyWith(syncStatus: status);
  }
}

/// Single day in a diet plan
class DietPlanDay {
  final String id;
  final int dayNumber; // 1-7 for weekly, 1-30+ for monthly
  final String? dayName;
  final List<PlannedMeal> meals;
  final NutritionTargets? daySpecificTargets;
  final String? notes;
  final Map<String, dynamic>? metadata;

  const DietPlanDay({
    required this.id,
    required this.dayNumber,
    this.dayName,
    this.meals = const [],
    this.daySpecificTargets,
    this.notes,
    this.metadata,
  });

  DietPlanDay copyWith({
    String? id,
    int? dayNumber,
    String? dayName,
    List<PlannedMeal>? meals,
    NutritionTargets? daySpecificTargets,
    String? notes,
    Map<String, dynamic>? metadata,
  }) {
    return DietPlanDay(
      id: id ?? this.id,
      dayNumber: dayNumber ?? this.dayNumber,
      dayName: dayName ?? this.dayName,
      meals: meals ?? this.meals,
      daySpecificTargets: daySpecificTargets ?? this.daySpecificTargets,
      notes: notes ?? this.notes,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'dayNumber': dayNumber,
      'dayName': dayName,
      'meals': meals.map((m) => m.toJson()).toList(),
      'daySpecificTargets': daySpecificTargets?.toJson(),
      'notes': notes,
      'metadata': metadata,
    };
  }

  factory DietPlanDay.fromJson(Map<String, dynamic> json) {
    return DietPlanDay(
      id: json['id'],
      dayNumber: json['dayNumber'],
      dayName: json['dayName'],
      meals: (json['meals'] as List?)
          ?.map((m) => PlannedMeal.fromJson(m))
          .toList() ?? [],
      daySpecificTargets: json['daySpecificTargets'] != null
          ? NutritionTargets.fromJson(json['daySpecificTargets'])
          : null,
      notes: json['notes'],
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
    );
  }
}

/// Planned meal in a diet plan
class PlannedMeal {
  final String id;
  final String name;
  final String? description;
  final String? recipe; 
  final MealType mealType;
  final List<PlannedFood> foods;
  final String? instructions;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int servings;
  final List<String>? tags;
  final String? imageUrl;

  const PlannedMeal({
    required this.id,
    required this.name,
    this.description,
    this.recipe,
    required this.mealType,
    this.foods = const [],
    this.instructions,
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.servings = 1,
    this.tags,
    this.imageUrl,
  });

  PlannedMeal copyWith({
    String? id,
    String? name,
    MealType? mealType,
    List<PlannedFood>? foods,
    String? instructions,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    int? servings,
    List<String>? tags,
    String? imageUrl,
  }) {
    return PlannedMeal(
      id: id ?? this.id,
      name: name ?? this.name,
      mealType: mealType ?? this.mealType,
      foods: foods ?? this.foods,
      instructions: instructions ?? this.instructions,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      servings: servings ?? this.servings,
      tags: tags ?? this.tags,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mealType': mealType.name,
      'foods': foods.map((f) => f.toJson()).toList(),
      'instructions': instructions,
      'prepTimeMinutes': prepTimeMinutes,
      'cookTimeMinutes': cookTimeMinutes,
      'servings': servings,
      'tags': tags,
      'imageUrl': imageUrl,
    };
  }

  factory PlannedMeal.fromJson(Map<String, dynamic> json) {
    return PlannedMeal(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      recipe: json['recipe'],
      mealType: MealType.values.byName(json['mealType']),
      foods: (json['foods'] as List?)
          ?.map((f) => PlannedFood.fromJson(f))
          .toList() ?? [],
      instructions: json['instructions'],
      prepTimeMinutes: json['prepTimeMinutes'],
      cookTimeMinutes: json['cookTimeMinutes'],
      servings: json['servings'] ?? 1,
      tags: json['tags'] != null ? List<String>.from(json['tags']) : null,
      imageUrl: json['imageUrl'],
    );
  }

  // Calculate total nutrition for this meal
  NutritionInfo get totalNutrition {
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;
    double totalFiber = 0;
    double totalSugar = 0;
    double totalSodium = 0;

    for (final food in foods) {
      final nutrition = food.nutrition;
      final multiplier = food.quantity;
      
      totalCalories += nutrition.calories * multiplier;
      totalProtein += nutrition.protein * multiplier;
      totalCarbs += nutrition.carbs * multiplier;
      totalFat += nutrition.fat * multiplier;
      totalFiber += nutrition.fiber * multiplier;
      totalSugar += nutrition.sugar * multiplier;
      totalSodium += nutrition.sodium * multiplier;
    }

    return NutritionInfo(
      calories: totalCalories,
      protein: totalProtein,
      carbs: totalCarbs,
      fat: totalFat,
      fiber: totalFiber,
      sugar: totalSugar,
      sodium: totalSodium,
    );
  }
}

/// Food item in a planned meal
class PlannedFood {
  final String id;
  final String foodId;
  final String name;
  final String? brandName;
  final String? description;
  final String? recipe;
  final double quantity;
  final String unit;
  final NutritionInfo nutrition; // per unit
  final bool isOptional;
  final List<String>? alternatives;

  const PlannedFood({
    required this.id,
    required this.foodId,
    required this.name,
    this.description,
    this.recipe,
    this.brandName,
    required this.quantity,
    required this.unit,
    required this.nutrition,
    this.isOptional = false,
    this.alternatives,
  });

  PlannedFood copyWith({
    String? id,
    String? foodId,
    String? name,
    String? brandName,
    double? quantity,
    String? unit,
    NutritionInfo? nutrition,
    bool? isOptional,
    List<String>? alternatives,
  }) {
    return PlannedFood(
      id: id ?? this.id,
      foodId: foodId ?? this.foodId,
      name: name ?? this.name,
      brandName: brandName ?? this.brandName,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      nutrition: nutrition ?? this.nutrition,
      isOptional: isOptional ?? this.isOptional,
      alternatives: alternatives ?? this.alternatives,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'foodId': foodId,
      'name': name,
      'description': description,
      'recipe': recipe,
      'brandName': brandName,
      'quantity': quantity,
      'unit': unit,
      'nutrition': nutrition.toJson(),
      'isOptional': isOptional,
      'alternatives': alternatives,
    };
  }

  factory PlannedFood.fromJson(Map<String, dynamic> json) {
    return PlannedFood(
      id: json['id'],
      foodId: json['foodId'],
      name: json['name'],
      brandName: json['brandName'],
      quantity: json['quantity'].toDouble(),
      unit: json['unit'],
      nutrition: NutritionInfo.fromJson(json['nutrition']),
      isOptional: json['isOptional'] ?? false,
      alternatives: json['alternatives'] != null
          ? List<String>.from(json['alternatives'])
          : null,
    );
  }
}

/// Nutrition targets for a diet plan
class NutritionTargets {
  final double? dailyCalories;
  final double? dailyProtein;
  final double? dailyCarbs;
  final double? dailyFat;
  final double? dailyFiber;
  final double? dailySodium;
  final double? dailyWater;
  final Map<String, double>? macroRatios; // protein, carbs, fats as percentages
  final Map<String, double>? vitamins;
  final Map<String, double>? minerals;

  const NutritionTargets({
    this.dailyCalories,
    this.dailyProtein,
    this.dailyCarbs,
    this.dailyFat,
    this.dailyFiber,
    this.dailySodium,
    this.dailyWater,
    this.macroRatios,
    this.vitamins,
    this.minerals,
  });

  NutritionTargets copyWith({
    double? dailyCalories,
    double? dailyProtein,
    double? dailyCarbs,
    double? dailyFat,
    double? dailyFiber,
    double? dailySodium,
    double? dailyWater,
    Map<String, double>? macroRatios,
    Map<String, double>? vitamins,
    Map<String, double>? minerals,
  }) {
    return NutritionTargets(
      dailyCalories: dailyCalories ?? this.dailyCalories,
      dailyProtein: dailyProtein ?? this.dailyProtein,
      dailyCarbs: dailyCarbs ?? this.dailyCarbs,
      dailyFat: dailyFat ?? this.dailyFat,
      dailyFiber: dailyFiber ?? this.dailyFiber,
      dailySodium: dailySodium ?? this.dailySodium,
      dailyWater: dailyWater ?? this.dailyWater,
      macroRatios: macroRatios ?? this.macroRatios,
      vitamins: vitamins ?? this.vitamins,
      minerals: minerals ?? this.minerals,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dailyCalories': dailyCalories,
      'dailyProtein': dailyProtein,
      'dailyCarbs': dailyCarbs,
      'dailyFat': dailyFat,
      'dailyFiber': dailyFiber,
      'dailySodium': dailySodium,
      'dailyWater': dailyWater,
      'macroRatios': macroRatios,
      'vitamins': vitamins,
      'minerals': minerals,
    };
  }

  factory NutritionTargets.fromJson(Map<String, dynamic> json) {
    return NutritionTargets(
      dailyCalories: json['dailyCalories']?.toDouble(),
      dailyProtein: json['dailyProtein']?.toDouble(),
      dailyCarbs: json['dailyCarbs']?.toDouble(),
      dailyFat: json['dailyFat']?.toDouble(),
      dailyFiber: json['dailyFiber']?.toDouble(),
      dailySodium: json['dailySodium']?.toDouble(),
      dailyWater: json['dailyWater']?.toDouble(),
      macroRatios: json['macroRatios'] != null
          ? Map<String, double>.from(json['macroRatios'])
          : null,
      vitamins: json['vitamins'] != null
          ? Map<String, double>.from(json['vitamins'])
          : null,
      minerals: json['minerals'] != null
          ? Map<String, double>.from(json['minerals'])
          : null,
    );
  }
}

/// Diet plan metadata
class DietPlanMetadata {
  final String? createdBy; // user, nutritionist, ai
  final String? source; // manual, imported, generated
  final String? aiModel; // gpt-4, gemini, etc.
  final DateTime? aiGeneratedAt;
  final String? aiPrompt;
  final double? difficulty; // 1-5 scale
  final double? rating;
  final int? reviewCount;
  final List<String> tags;
  final Map<String, dynamic>? additionalInfo;

  const DietPlanMetadata({
    this.createdBy,
    this.source,
    this.aiModel,
    this.aiGeneratedAt,
    this.aiPrompt,
    this.difficulty,
    this.rating,
    this.reviewCount,
    this.tags = const [],
    this.additionalInfo,
  });

  DietPlanMetadata copyWith({
    String? createdBy,
    String? source,
    String? aiModel,
    DateTime? aiGeneratedAt,
    String? aiPrompt,
    double? difficulty,
    double? rating,
    int? reviewCount,
    List<String>? tags,
    Map<String, dynamic>? additionalInfo,
  }) {
    return DietPlanMetadata(
      createdBy: createdBy ?? this.createdBy,
      source: source ?? this.source,
      aiModel: aiModel ?? this.aiModel,
      aiGeneratedAt: aiGeneratedAt ?? this.aiGeneratedAt,
      aiPrompt: aiPrompt ?? this.aiPrompt,
      difficulty: difficulty ?? this.difficulty,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      tags: tags ?? this.tags,
      additionalInfo: additionalInfo ?? this.additionalInfo,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdBy': createdBy,
      'source': source,
      'aiModel': aiModel,
      'aiGeneratedAt': aiGeneratedAt?.toIso8601String(),
      'aiPrompt': aiPrompt,
      'difficulty': difficulty,
      'rating': rating,
      'reviewCount': reviewCount,
      'tags': tags,
      'additionalInfo': additionalInfo,
    };
  }

  factory DietPlanMetadata.fromJson(Map<String, dynamic> json) {
    return DietPlanMetadata(
      createdBy: json['createdBy'],
      source: json['source'],
      aiModel: json['aiModel'],
      aiGeneratedAt: json['aiGeneratedAt'] != null 
          ? DateTime.parse(json['aiGeneratedAt']) 
          : null,
      aiPrompt: json['aiPrompt'],
      difficulty: json['difficulty']?.toDouble(),
      rating: json['rating']?.toDouble(),
      reviewCount: json['reviewCount'],
      tags: List<String>.from(json['tags'] ?? []),
      additionalInfo: json['additionalInfo'] != null
          ? Map<String, dynamic>.from(json['additionalInfo'])
          : null,
    );
  }
}

/// Recipe with detailed instructions
class Recipe {
  final String id;
  final String name;
  final String? description;
  final List<RecipeIngredient> ingredients;
  final List<RecipeInstruction> instructions;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int servings;
  final RecipeDifficulty difficulty;
  final List<String> tags;
  final NutritionInfo? nutritionPerServing;
  final String? imageUrl;
  final List<String>? images;
  final double? rating;
  final int? reviewCount;
  final DateTime updatedAt;
  final DateTime createdAt;

  Recipe({
    required this.id,
    required this.name,
    this.description,
    this.ingredients = const [],
    this.instructions = const [],
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.servings = 1,
    this.difficulty = RecipeDifficulty.medium,
    this.tags = const [],
    this.nutritionPerServing,
    this.imageUrl,
    this.images,
    this.rating,
    this.reviewCount,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) : updatedAt = updatedAt ?? DateTime.now(),
       createdAt = createdAt ?? DateTime.now();

  Recipe copyWith({
    String? id,
    String? name,
    String? description,
    List<RecipeIngredient>? ingredients,
    List<RecipeInstruction>? instructions,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    int? servings,
    RecipeDifficulty? difficulty,
    List<String>? tags,
    NutritionInfo? nutritionPerServing,
    String? imageUrl,
    List<String>? images,
    double? rating,
    int? reviewCount,
    DateTime? updatedAt,
    DateTime? createdAt,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      servings: servings ?? this.servings,
      difficulty: difficulty ?? this.difficulty,
      tags: tags ?? this.tags,
      nutritionPerServing: nutritionPerServing ?? this.nutritionPerServing,
      imageUrl: imageUrl ?? this.imageUrl,
      images: images ?? this.images,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      updatedAt: updatedAt ?? DateTime.now(),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'ingredients': ingredients.map((i) => i.toJson()).toList(),
      'instructions': instructions.map((i) => i.toJson()).toList(),
      'prepTimeMinutes': prepTimeMinutes,
      'cookTimeMinutes': cookTimeMinutes,
      'servings': servings,
      'difficulty': difficulty.name,
      'tags': tags,
      'nutritionPerServing': nutritionPerServing?.toJson(),
      'imageUrl': imageUrl,
      'images': images,
      'rating': rating,
      'reviewCount': reviewCount,
      'updatedAt': updatedAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      ingredients: (json['ingredients'] as List?)
          ?.map((i) => RecipeIngredient.fromJson(i))
          .toList() ?? [],
      instructions: (json['instructions'] as List?)
          ?.map((i) => RecipeInstruction.fromJson(i))
          .toList() ?? [],
      prepTimeMinutes: json['prepTimeMinutes'],
      cookTimeMinutes: json['cookTimeMinutes'],
      servings: json['servings'] ?? 1,
      difficulty: RecipeDifficulty.values.byName(json['difficulty'] ?? 'medium'),
      tags: List<String>.from(json['tags'] ?? []),
      nutritionPerServing: json['nutritionPerServing'] != null
          ? NutritionInfo.fromJson(json['nutritionPerServing'])
          : null,
      imageUrl: json['imageUrl'],
      images: json['images'] != null ? List<String>.from(json['images']) : null,
      rating: json['rating']?.toDouble(),
      reviewCount: json['reviewCount'],
      updatedAt: DateTime.parse(json['updatedAt']),
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

/// Recipe ingredient
class RecipeIngredient {
  final String name;
  final double amount;
  final String unit;
  final bool isOptional;
  final String? notes;

  const RecipeIngredient({
    required this.name,
    required this.amount,
    required this.unit,
    this.isOptional = false,
    this.notes,
  });

  RecipeIngredient copyWith({
    String? name,
    double? amount,
    String? unit,
    bool? isOptional,
    String? notes,
  }) {
    return RecipeIngredient(
      name: name ?? this.name,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      isOptional: isOptional ?? this.isOptional,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': amount,
      'unit': unit,
      'isOptional': isOptional,
      'notes': notes,
    };
  }

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      name: json['name'],
      amount: json['amount'].toDouble(),
      unit: json['unit'],
      isOptional: json['isOptional'] ?? false,
      notes: json['notes'],
    );
  }
}

/// Recipe instruction step
class RecipeInstruction {
  final int stepNumber;
  final String instruction;
  final int? durationMinutes;
  final String? imageUrl;
  final List<String>? tips;

  const RecipeInstruction({
    required this.stepNumber,
    required this.instruction,
    this.durationMinutes,
    this.imageUrl,
    this.tips,
  });

  RecipeInstruction copyWith({
    int? stepNumber,
    String? instruction,
    int? durationMinutes,
    String? imageUrl,
    List<String>? tips,
  }) {
    return RecipeInstruction(
      stepNumber: stepNumber ?? this.stepNumber,
      instruction: instruction ?? this.instruction,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      imageUrl: imageUrl ?? this.imageUrl,
      tips: tips ?? this.tips,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'stepNumber': stepNumber,
      'instruction': instruction,
      'durationMinutes': durationMinutes,
      'imageUrl': imageUrl,
      'tips': tips,
    };
  }

  factory RecipeInstruction.fromJson(Map<String, dynamic> json) {
    return RecipeInstruction(
      stepNumber: json['stepNumber'],
      instruction: json['instruction'],
      durationMinutes: json['durationMinutes'],
      imageUrl: json['imageUrl'],
      tips: json['tips'] != null ? List<String>.from(json['tips']) : null,
    );
  }
}

/// Enums for diet plan data
enum DietPlanType {
  custom,
  weightLoss,
  weightGain,
  maintenance,
  bulking,
  cutting,
  keto,
  paleo,
  mediterranean,
  vegetarian,
  vegan,
  lowCarb,
  highProtein,
  glutenFree,
  dairyfree
}

enum MealType { breakfast, lunch, dinner, snack }

enum RecipeDifficulty { easy, medium, hard }

// Import NutritionInfo from daily_log_models.dart
class NutritionInfo {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final double sodium;
  final Map<String, double>? vitamins;
  final Map<String, double>? minerals;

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