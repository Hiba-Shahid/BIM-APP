import 'package:flutter/material.dart';
import '../../data/models/diet_plan_models.dart';

class AiDietPlanMealDetailScreen extends StatefulWidget {
  final DietPlan plan;
  final String planId;

  const AiDietPlanMealDetailScreen({
    super.key,
    required this.plan,
    required this.planId,
  });

  @override
  State<AiDietPlanMealDetailScreen> createState() =>
      _AiDietPlanMealDetailScreenState();
}

class _AiDietPlanMealDetailScreenState
    extends State<AiDietPlanMealDetailScreen> {
  int _selectedDayIndex = 0;
  int _selectedMealIndex = 0;

  MealDetails? _selectedMealDetails;

  @override
  void initState() {
    super.initState();
    if (widget.plan.days.isNotEmpty) {
      _selectedDayIndex = 0;
      if (widget.plan.days[0].meals.isNotEmpty) {
        _selectedMealIndex = 0;
        _selectedMealDetails = _convertPlannedMealToDetails(
          widget.plan.days[0].meals[0],
        );
      }
    }
  }

  MealDetails _convertPlannedMealToDetails(PlannedMeal meal) {
    // Build ingredients list from foods
    final ingredients = meal.foods.map((food) {
      final unit = food.unit.isNotEmpty ? food.unit : '';
      final qty = food.quantity > 0 ? '${food.quantity}' : '';
      return unit.isNotEmpty || qty.isNotEmpty
          ? '${food.name} - $qty $unit'.trim()
          : food.name;
    }).toList();

    // Calculate total nutrition
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (final food in meal.foods) {
      final nutrition = food.nutrition;
      final multiplier = food.quantity / 100; // Assuming nutrition is per 100g
      totalCalories += (nutrition.calories ?? 0) * multiplier;
      totalProtein += (nutrition.protein ?? 0) * multiplier;
      totalCarbs += (nutrition.carbs ?? 0) * multiplier;
      totalFat += (nutrition.fat ?? 0) * multiplier;
    }

    final caloriesText = '~${totalCalories.toInt()} kcal';
    final macrosText =
        'Protein ${totalProtein.toInt()}g | Carbs ${totalCarbs.toInt()}g | Fat ${totalFat.toInt()}g';

    // Build raw text for debugging
    final rawTextParts = <String>[];
    if (meal.name.isNotEmpty) rawTextParts.add('Name: ${meal.name}');
    if (ingredients.isNotEmpty) {
      rawTextParts.add('Ingredients:\n${ingredients.map((i) => '  - $i').join('\n')}');
    }
    if (meal.instructions != null && meal.instructions!.isNotEmpty) {
      rawTextParts.add('Instructions: ${meal.instructions}');
    }
    rawTextParts.add('Nutrition: $caloriesText | $macrosText');

    return MealDetails(
      name: meal.name.isNotEmpty ? meal.name : _mealTypeLabel(meal.mealType),
      ingredients: ingredients,
      preparation: meal.instructions,
      calories: caloriesText,
      macros: macrosText,
      rawText: rawTextParts.join('\n\n'),
    );
  }

  String _mealTypeLabel(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
      case MealType.snack:
        return 'Snack';
      default:
        return 'Meal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final days = widget.plan.days;
    final selectedDay = days.isNotEmpty && _selectedDayIndex < days.length
        ? days[_selectedDayIndex]
        : null;
    final meals = selectedDay?.meals ?? [];
    final selectedMeal =
        meals.isNotEmpty && _selectedMealIndex < meals.length
            ? meals[_selectedMealIndex]
            : null;

    return Scaffold(
      backgroundColor: Color(0xFFE8F5E9),
      appBar: AppBar(
        title: const Text(
          'AI Meal Details',
          style: TextStyle(color: Color(0xFF2D5740)),
        ),
        backgroundColor: Color(0xFFA4C3B2),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xFF2D5740)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFA4C3B2),
              Color(0xFFE8F5E9),
            ],
          ),
        ),
        child: days.isEmpty
            ? Center(
                child: Text(
                  'No meals found for this plan.',
                  style: TextStyle(color: Color(0xFF2D5740)),
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Day',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2D5740),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: days.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final day = days[index];
                                final isSelected = index == _selectedDayIndex;
                                final dayLabel = day.dayName?.isNotEmpty == true
                                    ? day.dayName!
                                    : 'Day ${day.dayNumber}';
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? LinearGradient(
                                            colors: [
                                              Color(0xFF5DB075),
                                              Color(0xFF92CDA8),
                                            ],
                                          )
                                        : null,
                                    color: isSelected
                                        ? null
                                        : Colors.white.withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Color(0xFFA4C3B2),
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () {
                                        setState(() {
                                          _selectedDayIndex = index;
                                          _selectedMealIndex = 0;
                                          // Update selected meal details
                                          if (days[index].meals.isNotEmpty) {
                                            _selectedMealDetails =
                                                _convertPlannedMealToDetails(
                                              days[index].meals[0],
                                            );
                                          } else {
                                            _selectedMealDetails = null;
                                          }
                                        });
                                      },
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          dayLabel,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : Color(0xFF2D5740),
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Select Meal',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2D5740),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (meals.isEmpty)
                            Text(
                              'No meals found for this day.',
                              style: TextStyle(color: Color(0xFF5D7866)),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: meals.asMap().entries.map((entry) {
                                final index = entry.key;
                                final meal = entry.value;
                                final isSelected = index == _selectedMealIndex;
                                final mealLabel = meal.name.isNotEmpty
                                    ? _mealTypeLabel(meal.mealType)
                                    : _mealTypeLabel(meal.mealType);
                                return Container(
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? LinearGradient(
                                            colors: [
                                              Color(0xFF5DB075),
                                              Color(0xFF92CDA8),
                                            ],
                                          )
                                        : null,
                                    color: isSelected
                                        ? null
                                        : Colors.white.withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Color(0xFFA4C3B2),
                                    ),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () {
                                        setState(() {
                                          _selectedMealIndex = index;
                                          _selectedMealDetails =
                                              _convertPlannedMealToDetails(meal);
                                        });
                                      },
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          mealLabel,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : Color(0xFF2D5740),
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Color(0xFFA4C3B2),
                          ),
                        ),
                        child: selectedMeal == null
                            ? Center(
                                child: Text(
                                  'Select a day and meal to view its details.',
                                  style: TextStyle(color: Color(0xFF5D7866)),
                                ),
                              )
                            : _selectedMealDetails == null
                                ? Center(
                                    child: Text(
                                      'No details available for this meal.',
                                      style: TextStyle(color: Color(0xFF5D7866)),
                                    ),
                                  )
                                : SingleChildScrollView(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _selectedMealDetails!.name,
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2D5740),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        if ((_selectedMealDetails!.calories ?? '')
                                            .isNotEmpty)
                                          _DetailBlock(
                                            title: 'Calories',
                                            child: Text(
                                              _selectedMealDetails!.calories!,
                                              style: TextStyle(
                                                color: Color(0xFF2D5740)
                                                    .withOpacity(0.9),
                                              ),
                                            ),
                                          ),
                                        if ((_selectedMealDetails!.macros ?? '')
                                            .isNotEmpty)
                                          _DetailBlock(
                                            title: 'Macros',
                                            child: Text(
                                              _selectedMealDetails!.macros!,
                                              style: TextStyle(
                                                color: Color(0xFF2D5740)
                                                    .withOpacity(0.9),
                                              ),
                                            ),
                                          ),
                                        if (_selectedMealDetails!
                                            .ingredients.isNotEmpty)
                                          _DetailBlock(
                                            title: 'Ingredients',
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: _selectedMealDetails!
                                                  .ingredients
                                                  .map(
                                                    (i) => Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                        bottom: 6,
                                                      ),
                                                      child: Row(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            '•  ',
                                                            style: TextStyle(
                                                              color: Color(
                                                                      0xFF2D5740)
                                                                  .withOpacity(
                                                                      0.7),
                                                            ),
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              i,
                                                              style: TextStyle(
                                                                color: Color(
                                                                        0xFF2D5740)
                                                                    .withOpacity(
                                                                        0.9),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ),
                                        if ((_selectedMealDetails!.preparation ??
                                                '')
                                            .isNotEmpty)
                                          _DetailBlock(
                                            title: 'Preparation',
                                            child: Text(
                                              _selectedMealDetails!.preparation!,
                                              style: TextStyle(
                                                height: 1.5,
                                                color: Color(0xFF2D5740)
                                                    .withOpacity(0.9),
                                              ),
                                            ),
                                          ),
                                        _DetailBlock(
                                          title: 'Raw AI Text',
                                          child: Text(
                                            _selectedMealDetails!.rawText,
                                            style: TextStyle(
                                              height: 1.4,
                                              fontSize: 13,
                                              color: Color(0xFF2D5740)
                                                  .withOpacity(0.7),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class MealDetails {
  final String name;
  final List<String> ingredients;
  final String? preparation;
  final String? calories;
  final String? macros;
  final String rawText;

  MealDetails({
    required this.name,
    required this.ingredients,
    required this.preparation,
    required this.calories,
    required this.macros,
    required this.rawText,
  });
}

class _DetailBlock extends StatelessWidget {
  final String title;
  final Widget child;

  const _DetailBlock({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE91E63),
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
