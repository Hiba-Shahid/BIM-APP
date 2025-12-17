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
  late final Map<String, Map<String, String>> _mealsByDay;
  String? _selectedDayKey;
  String? _selectedMealKey;

  @override
  void initState() {
    super.initState();
    final aiText = widget.plan.description ?? '';
    _mealsByDay = _parseMeals(aiText);

    if (_mealsByDay.isNotEmpty) {
      _selectedDayKey = _mealsByDay.keys.first;
      final firstMeals = _mealsByDay[_selectedDayKey] ?? {};
      if (firstMeals.isNotEmpty) {
        _selectedMealKey = firstMeals.keys.first;
      }
    }
  }

  // Helper to extract only the meal plan section, skipping AI intro text
  String _extractMealPlanSection(String text) {
    final mealPlanStart = RegExp(
      r'(Day\s*1|7-Day Meal Plan|Meal Plan)',
      caseSensitive: false,
    );
    final match = mealPlanStart.firstMatch(text);
    if (match != null) {
      return text.substring(match.start);
    }
    return text; // fallback: return all
  }

  // Parse meals for each day and meal type (more flexible parsing)
  Map<String, Map<String, String>> _parseMeals(String text) {
    final Map<String, Map<String, String>> days = {};
    final cleanedText = _extractMealPlanSection(text);

    // Split by days (e.g., "Day 1", "Day 2", etc.)
    final dayRegex = RegExp(r'(Day\s*\d+)', caseSensitive: false);
    final dayMatches = dayRegex.allMatches(cleanedText).toList();

    for (int i = 0; i < dayMatches.length; i++) {
      final dayStart = dayMatches[i].start;
      final dayEnd = (i + 1 < dayMatches.length)
          ? dayMatches[i + 1].start
          : cleanedText.length;
      final dayText = cleanedText.substring(dayStart, dayEnd);

      final dayName = dayMatches[i].group(0)!.trim();
      days[dayName] = {};

      // More flexible meal heading regex: matches headings with/without newlines, with/without colon/dash
      final mealHeadingRegex = RegExp(
        r'(Breakfast|Lunch|Dinner|Snack|Morning Snack|Afternoon Snack|Evening Snack)[\s:\-]*([\s\S]*?)(?=(Breakfast|Lunch|Dinner|Snack|Morning Snack|Afternoon Snack|Evening Snack|$))',
        caseSensitive: false,
      );
      final mealMatches = mealHeadingRegex.allMatches(dayText);

      if (mealMatches.isNotEmpty) {
        for (final mealMatch in mealMatches) {
          final mealType = mealMatch.group(1)?.trim() ?? '';
          final mealContent = mealMatch.group(2)?.trim() ?? '';
          if (mealType.isNotEmpty && mealContent.isNotEmpty) {
            days[dayName]![mealType] = mealContent;
          }
        }
      } else {
        // Fallback: if no meals found, show the whole day's text under "All Meals"
        days[dayName]!['All Meals'] = dayText.trim();
      }
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final dayKeys = _mealsByDay.keys.toList();
    final mealsForSelectedDay =
        _selectedDayKey != null ? _mealsByDay[_selectedDayKey] ?? {} : {};
    final mealKeys = mealsForSelectedDay.keys.toList();
    final mealText = (_selectedMealKey != null)
        ? mealsForSelectedDay[_selectedMealKey]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Meal Details'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _mealsByDay.isEmpty
            ? const Center(child: Text('No meals found for this plan.'))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Day',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: dayKeys.map((dayKey) {
                        final isSelected = dayKey == _selectedDayKey;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(dayKey),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                _selectedDayKey = dayKey;
                                final meals = _mealsByDay[dayKey] ?? {};
                                _selectedMealKey =
                                    meals.isNotEmpty ? meals.keys.first : null;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select Meal',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (mealKeys.isEmpty)
                    const Text('No meals found for this day.')
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: mealKeys.map((mealKey) {
                        final isSelected = mealKey == _selectedMealKey;
                        return ChoiceChip(
                          label: Text(mealKey),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() {
                              _selectedMealKey = mealKey;
                            });
                          },
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withOpacity(0.5),
                        ),
                      ),
                      child: mealText == null
                          ? const Center(
                              child: Text(
                                  'Select a day and meal to view its details.'),
                            )
                          : SingleChildScrollView(
                              child: Text(
                                mealText,
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(height: 1.5),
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
