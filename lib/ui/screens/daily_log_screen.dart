import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/food_models.dart';
import '../../providers/calorie_log_provider.dart';
import '../widgets/primary_button.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CalorieLogProvider>().loadTodayLog();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CalorieLogProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: _buildAppBar(context, provider),
          body: _buildBody(context, provider),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => context.push('/food-capture'),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Add Food'),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, CalorieLogProvider provider) {
    return AppBar(
      title: const Text('Daily Log'),
      actions: [
        IconButton(
          icon: const Icon(Icons.calendar_today),
          onPressed: () => _selectDate(context, provider),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, CalorieLogProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateHeader(context, provider),
          const SizedBox(height: 16),
          _buildDailySummary(context, provider),
          const SizedBox(height: 24),
          _buildFoodsList(context, provider),
        ],
      ),
    );
  }

  Widget _buildDateHeader(BuildContext context, CalorieLogProvider provider) {
    final theme = Theme.of(context);
    final formatter = DateFormat('EEEE, MMMM d, y');
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.today,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              formatter.format(provider.selectedDate),
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (provider.selectedDate.day != DateTime.now().day ||
              provider.selectedDate.month != DateTime.now().month ||
              provider.selectedDate.year != DateTime.now().year)
            TextButton(
              onPressed: () => provider.selectDate(DateTime.now()),
              child: Text(
                'Today',
                style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDailySummary(BuildContext context, CalorieLogProvider provider) {
    final theme = Theme.of(context);
    final summary = provider.dailySummary;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Summary',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          // Calorie progress
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calories',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${summary.totalCalories.toInt()} / ${summary.calorieGoal}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              CircularProgressIndicator(
                value: summary.calorieProgress.clamp(0.0, 1.0),
                backgroundColor: theme.colorScheme.outline.withOpacity(0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  summary.goalExceeded 
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Macros breakdown
          Row(
            children: [
              Expanded(child: _buildMacroCard('Protein', summary.totalMacros.protein, 'g', Colors.red, theme)),
              const SizedBox(width: 8),
              Expanded(child: _buildMacroCard('Carbs', summary.totalMacros.carbs, 'g', Colors.orange, theme)),
              const SizedBox(width: 8),
              Expanded(child: _buildMacroCard('Fat', summary.totalMacros.fats, 'g', Colors.blue, theme)),
              const SizedBox(width: 8),
              Expanded(child: _buildMacroCard('Fiber', summary.totalMacros.fiber, 'g', Colors.green, theme)),
            ],
          ),
          
          if (summary.remainingCalories > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: theme.colorScheme.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${summary.remainingCalories.toInt()} calories remaining',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (summary.goalExceeded) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_outlined,
                    color: theme.colorScheme.error,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(-summary.remainingCalories).toInt()} calories over goal',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMacroCard(String label, double value, String unit, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value.toStringAsFixed(0),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            unit,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildFoodsList(BuildContext context, CalorieLogProvider provider) {
    final theme = Theme.of(context);
    final foods = provider.dailyLog;
    
    if (foods.isEmpty) {
      return _buildEmptyState(context, theme);
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Food Log (${foods.length} items)',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: foods.length,
          itemBuilder: (context, index) {
            final food = foods[index];
            return _buildFoodItem(context, food, provider, theme);
          },
        ),
      ],
    );
  }

  Widget _buildFoodItem(BuildContext context, FoodItem food, CalorieLogProvider provider, ThemeData theme) {
    final timeFormat = DateFormat('h:mm a');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (food.isEdited) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Edited',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.secondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${food.quantity.toStringAsFixed(1)}x ${food.portionSize} • ${timeFormat.format(food.timestamp)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) => _handleFoodAction(context, value, food, provider),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Edit Portion'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: Colors.red),
                      title: Text('Remove', style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Nutrition info
          Row(
            children: [
              _buildNutritionChip('${food.adjustedCalories.toInt()} cal', theme.colorScheme.primary, theme),
              const SizedBox(width: 8),
              _buildNutritionChip('${food.adjustedMacros.protein.toStringAsFixed(0)}g protein', Colors.red, theme),
              const SizedBox(width: 8),
              _buildNutritionChip('${food.adjustedMacros.carbs.toStringAsFixed(0)}g carbs', Colors.orange, theme),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionChip(String text, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(
            Icons.restaurant_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No food logged today',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start by capturing a photo of your food',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            text: 'Capture Food',
            onPressed: () => context.push('/food-capture'),
            icon: Icons.camera_alt_outlined,
          ),
        ],
      ),
    );
  }

  void _selectDate(BuildContext context, CalorieLogProvider provider) async {
    final date = await showDatePicker(
      context: context,
      initialDate: provider.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    
    if (date != null) {
      provider.selectDate(date);
    }
  }

  void _handleFoodAction(BuildContext context, String action, FoodItem food, CalorieLogProvider provider) {
    switch (action) {
      case 'edit':
        _editPortion(context, food, provider);
        break;
      case 'delete':
        _deleteFood(context, food, provider);
        break;
    }
  }

  void _editPortion(BuildContext context, FoodItem food, CalorieLogProvider provider) {
    showDialog(
      context: context,
      builder: (context) => EditPortionDialog(
        food: food,
        onSave: (updatedFood) => provider.updateFood(updatedFood),
      ),
    );
  }

  void _deleteFood(BuildContext context, FoodItem food, CalorieLogProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Food'),
        content: Text('Are you sure you want to remove "${food.name}" from your log?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.removeFood(food.id);
              Navigator.of(context).pop();
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class EditPortionDialog extends StatefulWidget {
  final FoodItem food;
  final Function(FoodItem) onSave;

  const EditPortionDialog({
    super.key,
    required this.food,
    required this.onSave,
  });

  @override
  State<EditPortionDialog> createState() => _EditPortionDialogState();
}

class _EditPortionDialogState extends State<EditPortionDialog> {
  late double _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.food.quantity;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final adjustedCalories = (widget.food.calories * _quantity).toInt();
    
    return AlertDialog(
      title: Text('Edit ${widget.food.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Adjust portion size:',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              IconButton(
                onPressed: _quantity > 0.25
                    ? () => setState(() => _quantity -= 0.25)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${_quantity.toStringAsFixed(1)}x',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      widget.food.portionSize,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _quantity < 10.0
                    ? () => setState(() => _quantity += 0.25)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$adjustedCalories calories',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final updatedFood = widget.food.copyWith(
              quantity: _quantity,
              isEdited: _quantity != 1.0,
            );
            widget.onSave(updatedFood);
            Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}