import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/diet_plan_models.dart';
import '../../data/stores/diet_plan_store.dart';
import '../../theme/app_colors.dart';

class CreateDietPlanScreen extends StatefulWidget {
  const CreateDietPlanScreen({super.key});

  @override
  State<CreateDietPlanScreen> createState() => _CreateDietPlanScreenState();
}

class _CreateDietPlanScreenState extends State<CreateDietPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  final DietPlanStore _dietPlanStore = DietPlanStore();

  DietPlanType _selectedType = DietPlanType.custom;
  int _selectedDuration = 7; // Default 7 days
  bool _isActive = false;
  bool _isSaving = false;
  DateTime _startDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeStore();
    // Set default nutrition values
    _caloriesController.text = '2000';
    _proteinController.text = '150';
    _carbsController.text = '250';
    _fatController.text = '67';
  }

  Future<void> _initializeStore() async {
    await _dietPlanStore.initialize();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _saveDietPlan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final nutritionTargets = NutritionTargets(
        dailyCalories: double.parse(_caloriesController.text),
        dailyProtein: double.parse(_proteinController.text),
        dailyCarbs: double.parse(_carbsController.text),
        dailyFat: double.parse(_fatController.text),
        dailyFiber: 25.0, // Default fiber target
        dailySodium: 2300.0, // Default sodium limit
      );

      const metadata = DietPlanMetadata(
        source: 'user_created',
        difficulty: 1.0, // Beginner level
        rating: 0.0,
        reviewCount: 0,
        tags: [],
      );

      // Generate days for the plan
      final days = List.generate(_selectedDuration, (index) {
        return DietPlanDay(
          id: 'day_${index + 1}_${DateTime.now().millisecondsSinceEpoch}',
          dayNumber: index + 1,
          dayName: _getDayName(index + 1),
          meals: [],
        );
      });

      final dietPlan = DietPlan(
        id: 'plan_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'current_user', // Replace with actual user ID
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        type: _selectedType,
        startDate: _startDate,
        endDate: _startDate.add(Duration(days: _selectedDuration)),
        isActive: _isActive,
        days: days,
        nutritionTargets: nutritionTargets,
        metadata: metadata,
      );

      final result = await _dietPlanStore.create(dietPlan);

      if (result.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Diet plan created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create plan: ${result.error}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  String _getDayName(int dayNumber) {
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];

    if (dayNumber <= 7) {
      return dayNames[dayNumber - 1];
    }

    return 'Day $dayNumber';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Create Diet Plan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveDietPlan,
              child: const Text(
                'Save',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildBasicInfoSection(),
            const SizedBox(height: 24),
            _buildPlanDetailsSection(),
            const SizedBox(height: 24),
            _buildNutritionTargetsSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Basic Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Plan Name *',
                hintText: 'e.g., My Weight Loss Plan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a plan name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'Describe your diet plan goals...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _isActive,
                  onChanged: (value) {
                    setState(() {
                      _isActive = value ?? false;
                    });
                  },
                ),
                const Text('Set as active plan'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanDetailsSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Plan Details',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<DietPlanType>(
              initialValue: _selectedType,
              decoration: const InputDecoration(
                labelText: 'Plan Type',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: DietPlanType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_getDietPlanTypeName(type)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedType = value ?? DietPlanType.custom;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _selectedDuration,
              decoration: const InputDecoration(
                labelText: 'Duration',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
              items: const [
                DropdownMenuItem(value: 7, child: Text('1 Week (7 days)')),
                DropdownMenuItem(value: 14, child: Text('2 Weeks (14 days)')),
                DropdownMenuItem(value: 21, child: Text('3 Weeks (21 days)')),
                DropdownMenuItem(value: 30, child: Text('1 Month (30 days)')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedDuration = value ?? 7;
                });
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Start Date'),
              subtitle: Text(
                '${_startDate.day}/${_startDate.month}/${_startDate.year}',
              ),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() {
                    _startDate = picked;
                  });
                }
              },
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionTargetsSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Nutrition Targets',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _caloriesController,
                    decoration: const InputDecoration(
                      labelText: 'Calories',
                      suffixText: 'kcal',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final calories = double.tryParse(value);
                      if (calories == null || calories <= 0) {
                        return 'Invalid';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _proteinController,
                    decoration: const InputDecoration(
                      labelText: 'Protein',
                      suffixText: 'g',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final protein = double.tryParse(value);
                      if (protein == null || protein < 0) {
                        return 'Invalid';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _carbsController,
                    decoration: const InputDecoration(
                      labelText: 'Carbs',
                      suffixText: 'g',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final carbs = double.tryParse(value);
                      if (carbs == null || carbs < 0) {
                        return 'Invalid';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _fatController,
                    decoration: const InputDecoration(
                      labelText: 'Fat',
                      suffixText: 'g',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final fat = double.tryParse(value);
                      if (fat == null || fat < 0) {
                        return 'Invalid';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You can adjust these targets later. Start with general recommendations and customize as needed.',
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDietPlanTypeName(DietPlanType type) {
    switch (type) {
      case DietPlanType.weightLoss:
        return 'Weight Loss';
      case DietPlanType.weightGain:
        return 'Weight Gain';
      case DietPlanType.maintenance:
        return 'Maintenance';
      case DietPlanType.bulking:
        return 'Bulking';
      case DietPlanType.cutting:
        return 'Cutting';
      case DietPlanType.keto:
        return 'Keto';
      case DietPlanType.vegan:
        return 'Vegan';
      case DietPlanType.vegetarian:
        return 'Vegetarian';
      case DietPlanType.paleo:
        return 'Paleo';
      case DietPlanType.mediterranean:
        return 'Mediterranean';
      case DietPlanType.lowCarb:
        return 'Low Carb';
      case DietPlanType.highProtein:
        return 'High Protein';
      case DietPlanType.glutenFree:
        return 'Gluten Free';
      case DietPlanType.dairyfree:
        return 'Dairy Free';
      case DietPlanType.custom:
        return 'Custom';
    }
  }
}
