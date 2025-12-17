import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../data/models/diet_plan_models.dart';
import '../../data/stores/diet_plan_store.dart';
import '../../router/app_routes.dart';

class ViewDietPlanScreen extends StatefulWidget {
  final String planId;

  const ViewDietPlanScreen({super.key, required this.planId});

  @override
  _ViewDietPlanScreenState createState() => _ViewDietPlanScreenState();
}

class _ViewDietPlanScreenState extends State<ViewDietPlanScreen> {
  late Future<DietPlan?> _planFuture;
  final _store = DietPlanStore();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeStore();
    _planFuture = _loadPlan();
  }

  Future<void> _initializeStore() async {
    await _store.initialize();
  }

  Future<DietPlan?> _loadPlan() async {
    final result = await _store.read(widget.planId);
    if (result.isSuccess) {
      return result.data;
    }
    return null;
  }

  Future<void> _setAsActivePlan() async {
    setState(() => _isLoading = true);

    final planResult = await _store.read(widget.planId);
    if (planResult.isSuccess && planResult.data != null) {
      final plan = planResult.data!;
      final result = await _store.setActivePlan(plan.userId, plan.id);

      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plan set as active!')),
        );
        setState(() {});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${result.error}')),
        );
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _deletePlan() async {
    final confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Diet Plan'),
        content: const Text(
            'Are you sure you want to delete this diet plan? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);

      final result = await _store.delete(widget.planId);

      setState(() => _isLoading = false);

      if (result.isSuccess && result.data == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plan deleted successfully')),
        );
        context.go(AppRoutes.dietPlans);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${result.error}')),
        );
      }
    }
  }

  Widget _buildMealCard(PlannedMeal meal) {
    final nutrition = meal.totalNutrition;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  meal.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(meal.mealType.name.toUpperCase()),
                  backgroundColor: _getMealTypeColor(meal.mealType),
                ),
              ],
            ),
            if ((meal.instructions ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                meal.instructions!,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildNutritionChip(
                  'Calories: ${nutrition.calories.toStringAsFixed(0)} kcal',
                  Icons.local_fire_department,
                ),
                _buildNutritionChip(
                  'Protein: ${nutrition.protein.toStringAsFixed(1)} g',
                  Icons.fitness_center,
                ),
                _buildNutritionChip(
                  'Carbs: ${nutrition.carbs.toStringAsFixed(1)} g',
                  Icons.grain,
                ),
                _buildNutritionChip(
                  'Fat: ${nutrition.fat.toStringAsFixed(1)} g',
                  Icons.water_drop,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getMealTypeColor(MealType type) {
    switch (type) {
      case MealType.breakfast:
        return Colors.orange[100]!;
      case MealType.lunch:
        return Colors.green[100]!;
      case MealType.dinner:
        return Colors.blue[100]!;
      case MealType.snack:
        return Colors.purple[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  Widget _buildNutritionChip(String text, IconData icon) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(text),
      backgroundColor: Colors.grey[50],
      side: BorderSide(color: Colors.grey[300]!),
    );
  }

  Widget _buildDaySchedule(DietPlanDay day) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Day ${day.dayNumber}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (day.meals.isNotEmpty) ...day.meals.map(_buildMealCard),
            if (day.meals.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No meals scheduled for this day',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Calculate duration in days
  int _calculateDuration(DietPlan plan) {
    if (plan.endDate != null) {
      return plan.endDate!.difference(plan.startDate).inDays;
    }
    // If no end date, return 1 or calculate based on schedule
    return plan.days.length ?? 1;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // Handle system back button
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.dietPlans);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Diet Plan'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.dietPlans);
              }
            },
          ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            )
          else
            PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'setActive',
                  child: Row(
                    children: [
                      Icon(Icons.star, size: 20),
                      SizedBox(width: 8),
                      Text('Set as Active'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    context.go('/diet-plans/edit/${widget.planId}');
                    break;
                  case 'setActive':
                    _setAsActivePlan();
                    break;
                  case 'delete':
                    _deletePlan();
                    break;
                }
              },
            ),
        ],
      ),
      body: FutureBuilder<DietPlan?>(
        future: _planFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    snapshot.hasError
                        ? 'Error loading diet plan'
                        : 'Diet plan not found',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.dietPlans),
                    child: const Text('Back to Diet Plans'),
                  ),
                ],
              ),
            );
          }

          final plan = snapshot.data!;
          final dateFormat = DateFormat('MMM dd, yyyy');
          final timeFormat = DateFormat('hh:mm a');
          final duration = _calculateDuration(plan);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              plan.name,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (plan.isActive)
                            Chip(
                              label: const Text('ACTIVE'),
                              backgroundColor: Colors.green[100],
                              side: const BorderSide(color: Colors.green),
                              labelStyle: TextStyle(color: Colors.green[800]),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          // REMOVED: plan.goal - Use plan.type instead or add if exists
                          Chip(
                            label: Text(plan.type.name.toUpperCase()),
                            backgroundColor: Colors.blue[50],
                          ),
                          Chip(
                            label: Text('$duration days'),
                            backgroundColor: Colors.purple[50],
                          ),
                          // If your DietPlan has a healthGoal or similar property, use it:
                          // Chip(
                          //   label: Text(plan.healthGoal.toUpperCase()),
                          //   backgroundColor: Colors.orange[50],
                          // ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start Date',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  dateFormat.format(plan.startDate),
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                          if (plan.endDate != null)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'End Date',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    dateFormat.format(plan.endDate!),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if ((plan.description ?? '').isNotEmpty) ...[
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(plan.description ?? ''),
                        const SizedBox(height: 16),
                      ],
                      const Divider(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildStatCard(
                            'Calories',
                            '${plan.nutritionTargets.dailyCalories ?? 0} kcal',
                            Icons.local_fire_department,
                            Colors.orange,
                          ),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'Protein',
                            '${plan.nutritionTargets.dailyProtein ?? 0}g',
                            Icons.fitness_center,
                            Colors.blue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildStatCard(
                            'Carbs',
                            '${plan.nutritionTargets.dailyCarbs ?? 0}g',
                            Icons.grain,
                            Colors.green,
                          ),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            'Fat',
                            '${plan.nutritionTargets.dailyFat ?? 0}g',
                            Icons.water_drop,
                            Colors.purple,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              if (plan.days.isNotEmpty)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildDaySchedule(plan.days[index]),
                    childCount: plan.days.length,
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (plan.allergens.isNotEmpty) ...[
                        const Text(
                          'Allergens to Avoid',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: plan.allergens
                              .map((allergen) => Chip(
                                    label: Text(allergen),
                                    backgroundColor: Colors.red[50],
                                    side: BorderSide(color: Colors.red[200]!),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Divider(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Created',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${dateFormat.format(plan.createdAt)} at ${timeFormat.format(plan.createdAt)}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Last Updated',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${dateFormat.format(plan.updatedAt)} at ${timeFormat.format(plan.updatedAt)}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/diet-plans/edit/${widget.planId}'),
        tooltip: 'Edit Plan',
        child: const Icon(Icons.edit),
      ),
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
