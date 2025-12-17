import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../router/app_routes.dart';
import '../../services/ai_diet_plan_service.dart';
import '../../models/user_profile.dart';
import '../widgets/primary_button.dart';
import '../../data/stores/diet_plan_store.dart';
import '../../data/models/diet_plan_models.dart';

class AIDietPlanScreen extends StatefulWidget {
  final UserProfile profile;
  final String healthGoal;
  final double? targetWeight;
  final String activityLevel;
  final String country;
  final String? province;
  final String? city;
  final String? region;
  final List<String> medicalConditions;
  final String? allergies;
  final String? pastMedicalConditions;

  const AIDietPlanScreen({
    super.key,
    required this.profile,
    required this.healthGoal,
    required this.targetWeight,
    required this.activityLevel,
    required this.country,
    required this.province,
    required this.city,
    required this.region,
    required this.medicalConditions,
    required this.allergies,
    required this.pastMedicalConditions,
  });

  @override
  State<AIDietPlanScreen> createState() => _AIDietPlanScreenState();
}

class _AIDietPlanScreenState extends State<AIDietPlanScreen> {
  late final AIDietPlanService _aiService;
  late final DietPlanStore _dietPlanStore;
  String? _dietPlan;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _chatHistory = [];

  @override
  void initState() {
    super.initState();
    _aiService = AIDietPlanService();
    _dietPlanStore = DietPlanStore();
    _generateDietPlan();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _generateDietPlan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final plan = await _aiService.generateDietPlan(
        profile: widget.profile,
        healthGoal: widget.healthGoal,
        targetWeight: widget.targetWeight,
        activityLevel: widget.activityLevel,
        country: widget.country,
        province: widget.province,
        city: widget.city,
        region: widget.region,
        medicalConditions: widget.medicalConditions,
        allergies: widget.allergies,
        pastMedicalConditions: widget.pastMedicalConditions,
      );

      setState(() {
        _dietPlan = plan;
        _isLoading = false;
        _chatHistory.add({
          'role': 'assistant',
          'message': plan,
        });
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error generating diet plan: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveDietPlan() async {
    if (_dietPlan == null || _dietPlan!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No diet plan to save'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Create a DietPlan object based on AI response
      // In the _saveDietPlan() method, update the DietPlan creation:
      final dietPlan = DietPlan(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'current_user', // Replace with actual user ID
        name: _generatePlanName(),
        // Store the full AI-generated plan text so other screens
        // (like AI Meal Details) can parse and display meal info.
        description: _dietPlan!,
        type: _getDietPlanTypeFromGoal(widget.healthGoal),
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 30)), // 30-day plan
        isActive: false,
        isAiGenerated: true, // Set this to true for AI-generated plans
        days: _createDaysFromPlan(_dietPlan!),
        nutritionTargets: _extractNutritionTargets(_dietPlan!),
        allergens: widget.allergies?.split(',') ?? [],
        restrictions: widget.medicalConditions,
        metadata: DietPlanMetadata(
          createdBy: 'ai',
          source: 'generated',
          tags: [
            'ai-generated',
            widget.healthGoal.toLowerCase(),
            widget.profile.dietType.displayName.toLowerCase(),
          ],
          additionalInfo: {
            'healthGoal': widget.healthGoal,
            'targetWeight': widget.targetWeight,
            'activityLevel': widget.activityLevel,
            'medicalConditions': widget.medicalConditions,
            'allergies': widget.allergies,
            'location': {
              'country': widget.country,
              'province': widget.province,
              'city': widget.city,
              'region': widget.region,
            },
          },
        ),
      );
      // Save to store
      final result = await _dietPlanStore.create(dietPlan);

      setState(() {
        _isSaving = false;
      });

      if (result.success) {
        _showSaveSuccessDialog(dietPlan.name);
      } else {
        throw Exception(result.error ?? 'Failed to save diet plan');
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving diet plan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _generatePlanName() {
    final goal = widget.healthGoal.toLowerCase();
    final date = DateTime.now();
    final formattedDate = '${date.month}/${date.day}/${date.year}';

    if (goal.contains('weight loss')) {
      return 'AI Weight Loss Plan - $formattedDate';
    } else if (goal.contains('muscle') || goal.contains('gain')) {
      return 'AI Muscle Gain Plan - $formattedDate';
    } else if (goal.contains('maintain')) {
      return 'AI Maintenance Plan - $formattedDate';
    } else if (goal.contains('performance')) {
      return 'AI Performance Plan - $formattedDate';
    } else {
      return 'AI Personalized Diet Plan - $formattedDate';
    }
  }

  DietPlanType _getDietPlanTypeFromGoal(String goal) {
    final lowerGoal = goal.toLowerCase();

    if (lowerGoal.contains('weight loss') ||
        lowerGoal.contains('lose weight')) {
      return DietPlanType.weightLoss;
    } else if (lowerGoal.contains('muscle gain') ||
        lowerGoal.contains('gain muscle')) {
      return DietPlanType.weightGain;
    } else if (lowerGoal.contains('maintain')) {
      return DietPlanType.maintenance;
    } else if (lowerGoal.contains('bulk')) {
      return DietPlanType.bulking;
    } else if (lowerGoal.contains('cut')) {
      return DietPlanType.cutting;
    } else {
      return DietPlanType.custom;
    }
  }

  List<DietPlanDay> _createDaysFromPlan(String plan) {
    final days = <DietPlanDay>[];
    final now = DateTime.now();

    // Create 7-day meal plan structure
    for (int i = 0; i < 7; i++) {
      final dayDate = now.add(Duration(days: i));
      final dayName = _getDayName(dayDate.weekday);

      days.add(DietPlanDay(
        id: 'day_${i + 1}',
        dayNumber: i + 1,
        dayName: dayName,
        meals: _createMealsForDay(i + 1),
      ));
    }

    return days;
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return '';
    }
  }

  List<PlannedMeal> _createMealsForDay(int dayNumber) {
    // Create basic meal structure for the day
    return [
      PlannedMeal(
        id: '${dayNumber}_breakfast',
        name: 'AI Breakfast',
        mealType: MealType.breakfast,
        foods: [
          _createFoodItem('Oatmeal', 100, 'g'),
          _createFoodItem('Greek Yogurt', 150, 'g'),
          _createFoodItem('Mixed Berries', 50, 'g'),
        ],
        instructions:
            'Mix all ingredients together. Add honey or sweetener if desired.',
        servings: 1,
        tags: ['healthy', 'high-protein', 'quick'],
      ),
      PlannedMeal(
        id: '${dayNumber}_lunch',
        name: 'AI Lunch',
        mealType: MealType.lunch,
        foods: [
          _createFoodItem('Grilled Chicken Breast', 150, 'g'),
          _createFoodItem('Brown Rice', 200, 'g'),
          _createFoodItem('Steamed Vegetables', 150, 'g'),
        ],
        instructions:
            'Grill chicken, cook rice, and steam vegetables. Serve together.',
        servings: 1,
        tags: ['balanced', 'high-protein', 'meal-prep'],
      ),
      PlannedMeal(
        id: '${dayNumber}_dinner',
        name: 'AI Dinner',
        mealType: MealType.dinner,
        foods: [
          _createFoodItem('Salmon Fillet', 180, 'g'),
          _createFoodItem('Quinoa', 150, 'g'),
          _createFoodItem('Roasted Asparagus', 120, 'g'),
        ],
        instructions:
            'Bake salmon, cook quinoa, roast asparagus with olive oil.',
        servings: 1,
        tags: ['omega-3', 'healthy-fats', 'easy'],
      ),
      PlannedMeal(
        id: '${dayNumber}_snack1',
        name: 'Morning Snack',
        mealType: MealType.snack,
        foods: [
          _createFoodItem('Almonds', 30, 'g'),
          _createFoodItem('Apple', 1, 'piece'),
        ],
        instructions: 'Enjoy almonds with an apple slice.',
        servings: 1,
        tags: ['snack', 'energy-boost'],
      ),
      PlannedMeal(
        id: '${dayNumber}_snack2',
        name: 'Afternoon Snack',
        mealType: MealType.snack,
        foods: [
          _createFoodItem('Protein Shake', 1, 'serving'),
          _createFoodItem('Banana', 1, 'piece'),
        ],
        instructions: 'Blend protein powder with water and banana.',
        servings: 1,
        tags: ['post-workout', 'recovery'],
      ),
    ];
  }

  PlannedFood _createFoodItem(String name, double quantity, String unit) {
    // Mock nutrition data - in real app, get from food database
    return PlannedFood(
      id: '${name.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
      foodId: 'food_${name.toLowerCase().replaceAll(' ', '_')}',
      name: name,
      quantity: quantity,
      unit: unit,
      nutrition: _getNutritionForFood(name, quantity),
    );
  }

  NutritionInfo _getNutritionForFood(String name, double quantity) {
    // Mock nutrition values per 100g
    final baseNutrition = switch (name.toLowerCase()) {
      'oatmeal' =>
        const NutritionInfo(calories: 389, protein: 13, carbs: 66, fat: 6.9),
      'greek yogurt' =>
        const NutritionInfo(calories: 59, protein: 10, carbs: 3.6, fat: 0.4),
      'mixed berries' =>
        const NutritionInfo(calories: 57, protein: 0.7, carbs: 14, fat: 0.3),
      'grilled chicken breast' =>
        const NutritionInfo(calories: 165, protein: 31, carbs: 0, fat: 3.6),
      'brown rice' =>
        const NutritionInfo(calories: 111, protein: 2.6, carbs: 23, fat: 0.9),
      'steamed vegetables' =>
        const NutritionInfo(calories: 35, protein: 2, carbs: 7, fat: 0.2),
      'salmon fillet' =>
        const NutritionInfo(calories: 208, protein: 20, carbs: 0, fat: 13),
      'quinoa' =>
        const NutritionInfo(calories: 120, protein: 4.4, carbs: 21, fat: 1.9),
      'roasted asparagus' =>
        const NutritionInfo(calories: 27, protein: 2.9, carbs: 5.2, fat: 0.2),
      'almonds' =>
        const NutritionInfo(calories: 579, protein: 21, carbs: 22, fat: 50),
      'apple' => const NutritionInfo(calories: 52, protein: 0.3, carbs: 14, fat: 0.2),
      'protein shake' =>
        const NutritionInfo(calories: 120, protein: 25, carbs: 3, fat: 1),
      'banana' =>
        const NutritionInfo(calories: 89, protein: 1.1, carbs: 23, fat: 0.3),
      _ => const NutritionInfo(calories: 100, protein: 10, carbs: 15, fat: 3),
    };

    // Scale nutrition based on quantity (assuming quantity in grams)
    final multiplier = quantity / 100;

    return baseNutrition.copyWith(
      calories: baseNutrition.calories * multiplier,
      protein: baseNutrition.protein * multiplier,
      carbs: baseNutrition.carbs * multiplier,
      fat: baseNutrition.fat * multiplier,
    );
  }

  NutritionTargets _extractNutritionTargets(String plan) {
    // Extract calories from plan
    final calories = _extractCaloriesFromPlan(plan);

    // Calculate macros based on standard ratios
    return NutritionTargets(
      dailyCalories: calories,
      dailyProtein: calories * 0.3 / 4, // 30% protein, 4 calories per gram
      dailyCarbs: calories * 0.4 / 4, // 40% carbs, 4 calories per gram
      dailyFat: calories * 0.3 / 9, // 30% fat, 9 calories per gram
      dailyWater: 2000.0, // 2 liters
    );
  }

  double _extractCaloriesFromPlan(String plan) {
    // Try to extract calories from the plan text
    final regex = RegExp(r'(\d+)\s*calories?', caseSensitive: false);
    final match = regex.firstMatch(plan);
    if (match != null) {
      final extracted = double.tryParse(match.group(1)!);
      if (extracted != null && extracted > 0) {
        return extracted;
      }
    }

    // Default based on activity level
    return switch (widget.activityLevel.toLowerCase()) {
      'sedentary' => 2000.0,
      'light' => 2200.0,
      'moderate' => 2400.0,
      'intense' => 2800.0,
      'athlete' => 3200.0,
      _ => 2400.0,
    };
  }

  void _showSaveSuccessDialog(String planName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 12),
            Text('Plan Saved Successfully!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('"$planName" has been saved to your diet plans.'),
            const SizedBox(height: 8),
            Text(
              'You can now view it in your diet plans list.',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Optionally regenerate a new plan
            },
            child: const Text('Create Another'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go(AppRoutes.dietPlans);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
            ),
            child: const Text('View My Plans'),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text.trim();
    _messageController.clear();

    setState(() {
      _chatHistory.add({'role': 'user', 'message': message});
    });

    // Mock AI response - in real app, call AI service
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _chatHistory.add({
          'role': 'assistant',
          'message': _getMockAIResponse(message),
        });
      });
    });
  }

  String _getMockAIResponse(String message) {
    final lowerMessage = message.toLowerCase();

    if (lowerMessage.contains('calorie') || lowerMessage.contains('calories')) {
      return 'Based on your profile, your recommended daily calorie intake is approximately ${_extractCaloriesFromPlan(_dietPlan ?? '').toInt()} calories. This is calculated based on your TDEE (Total Daily Energy Expenditure) and health goals.';
    } else if (lowerMessage.contains('protein') ||
        lowerMessage.contains('carbs') ||
        lowerMessage.contains('fat')) {
      return 'Your macro targets are: Protein: ${(_extractCaloriesFromPlan(_dietPlan ?? '') * 0.3 / 4).toInt()}g, Carbs: ${(_extractCaloriesFromPlan(_dietPlan ?? '') * 0.4 / 4).toInt()}g, Fat: ${(_extractCaloriesFromPlan(_dietPlan ?? '') * 0.3 / 9).toInt()}g. These ratios support your ${widget.healthGoal} goal.';
    } else if (lowerMessage.contains('vegetarian') ||
        lowerMessage.contains('vegan')) {
      return 'I can suggest plant-based alternatives! For protein sources, consider tofu, tempeh, lentils, chickpeas, and quinoa. Would you like me to modify the plan for a ${widget.profile.dietType.displayName} diet?';
    } else if (lowerMessage.contains('snack') ||
        lowerMessage.contains('snacks')) {
      return 'Great question! Here are some healthy snack ideas for your plan:\n\n• Greek yogurt with berries\n• Apple slices with almond butter\n• Carrot sticks with hummus\n• Hard-boiled eggs\n• Mixed nuts\n• Protein smoothie';
    } else if (lowerMessage.contains('modify') ||
        lowerMessage.contains('change')) {
      return 'I can help you modify the plan! Please specify what you\'d like to change:\n1. Adjust calories/macros\n2. Change meal timings\n3. Add/remove specific foods\n4. Modify for dietary restrictions';
    } else {
      return 'Thanks for your question about your AI-generated diet plan! I\'m here to help explain any aspects of your personalized nutrition strategy. Could you be more specific about what you\'d like to know?';
    }
  }

  Widget _buildDietPlanView(ThemeData theme) {
    return Column(
      children: [
        // Header Section
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Colors.deepPurple,
                Colors.deepPurpleAccent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.deepPurple.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI-Powered Diet Plan',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Personalized for ${widget.profile.name}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildTag('Goal: ${widget.healthGoal}', theme, Colors.white),
                  _buildTag('Diet: ${widget.profile.dietType.displayName}',
                      theme, Colors.white),
                  _buildTag(
                      'Activity: ${widget.activityLevel}', theme, Colors.white),
                  if (widget.targetWeight != null)
                    _buildTag('Target: ${widget.targetWeight} kg', theme,
                        Colors.white),
                ],
              ),
            ],
          ),
        ),

        // Plan Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                // AI Plan Text
                if (_dietPlan != null && _dietPlan!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.deepPurple.withOpacity(0.1),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.text_snippet,
                              color: Colors.deepPurple,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'AI-Generated Plan',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _dietPlan!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.6,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Chat History
                if (_chatHistory.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.grey[200]!,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'AI Chat',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ..._chatHistory.map((entry) {
                          final isUser = entry['role'] == 'user';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? Colors.deepPurple.withOpacity(0.05)
                                  : Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isUser
                                    ? Colors.deepPurple.withOpacity(0.1)
                                    : Colors.grey[200]!,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isUser ? Icons.person : Icons.auto_awesome,
                                  size: 20,
                                  color: isUser
                                      ? Colors.deepPurple
                                      : Colors.orange,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    entry['message']!,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                const SizedBox(height: 100), // Space for bottom buttons
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTag(String text, ThemeData theme, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 1,
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: Text(
          'AI Diet Planner',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _generateDietPlan,
            tooltip: 'Regenerate plan',
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            onPressed: _saveDietPlan,
            tooltip: 'Save plan',
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_isLoading)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      color: Colors.deepPurple,
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Creating Your AI Diet Plan',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'AI is analyzing your profile and preferences...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.error_outline,
                        size: 56,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Oops! Something went wrong',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      text: 'Try Again',
                      onPressed: _generateDietPlan,
                      type: ButtonType.filled,
                    ),
                  ],
                ),
              ),
            )
          else
            _buildDietPlanView(theme),

          // Bottom Action Bar
          if (!_isLoading && _errorMessage == null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor,
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Chat Input
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                decoration: InputDecoration(
                                  hintText: 'Ask AI about your plan...',
                                  hintStyle: TextStyle(
                                    color: theme.colorScheme.onSurface
                                        .withOpacity(0.4),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                ),
                                onSubmitted: (_) => _sendMessage(),
                              ),
                            ),
                            IconButton(
                              onPressed: _sendMessage,
                              icon: const Icon(
                                Icons.send,
                                color: Colors.deepPurple,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Save Button
                    _isSaving
                        ? const CircularProgressIndicator()
                        : ElevatedButton.icon(
                            onPressed: _saveDietPlan,
                            icon: const Icon(Icons.save, size: 18),
                            label: const Text('Save Plan'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
