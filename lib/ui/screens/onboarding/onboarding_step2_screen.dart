import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import '../../../theme/app_colors.dart';

enum HealthGoal {
  weightLoss,
  weightGain,
  maintainWeight,
  buildMuscle,
  fatLoss,
  improveStamina,
  healthyLiving
}

class OnboardingStep2Screen extends StatefulWidget {
  const OnboardingStep2Screen({super.key});

  @override
  State<OnboardingStep2Screen> createState() => _OnboardingStep2ScreenState();
}

class _OnboardingStep2ScreenState extends State<OnboardingStep2Screen> {
  HealthGoal? _selectedGoal;
  final _targetWeightController = TextEditingController();
  bool _isMetric = true;

  @override
  void initState() {
    super.initState();
    _loadPreviousData();
  }

  @override
  void dispose() {
    _targetWeightController.dispose();
    super.dispose();
  }

  Future<void> _loadPreviousData() async {
    await DataManager.instance.ensureInitialized();
    final result =
        await DataManager.instance.onboardingStore.getProgress('user_1');

    if (result.isSuccess && result.data != null) {
      final step2 = result.data!.steps['step2'];
      final step1 = result.data!.steps['step1'];

      setState(() {
        if (step2?.data != null) {
          final goal = step2!.data!['goal'];
          if (goal != null) {
            _selectedGoal = HealthGoal.values.firstWhere(
              (e) => e.toString() == 'HealthGoal.$goal',
            );
          }
          final weight = step2.data!['targetWeight'];
          if (weight != null) {
            _targetWeightController.text = weight.toString();
          }
        }
        if (step1?.data != null) {
          _isMetric = step1!.data!['isMetric'] ?? true;
        }
      });
    }
  }

  void _saveData() {
    DataManager.instance.onboardingStore.updateStep(
      'user_1',
      'step2',
      OnboardingStep(
        id: 'step2',
        title: 'Health Goal',
        description: 'Select your health goal',
        type: OnboardingStepType.goals,
        data: {
          'goal': _selectedGoal.toString().split('.').last,
          'targetWeight': _targetWeightController.text.isNotEmpty
              ? double.tryParse(_targetWeightController.text)
              : null,
        },
        isCompleted: false,
      ),
    );
  }

  void _next() {
    if (_selectedGoal != null) {
      _saveData();
      context.go(AppRoutes.onboardingStep3);
    }
  }

  String _description(HealthGoal goal) {
    switch (goal) {
      case HealthGoal.weightLoss:
        return 'Reduce weight with healthy nutrition.';
      case HealthGoal.weightGain:
        return 'Gain weight in a healthy, controlled way.';
      case HealthGoal.maintainWeight:
        return 'Maintain your current body weight.';
      case HealthGoal.buildMuscle:
        return 'Build muscle and improve strength.';
      case HealthGoal.fatLoss:
        return 'Lose fat while preserving muscle.';
      case HealthGoal.improveStamina:
        return 'Improve endurance and stamina.';
      case HealthGoal.healthyLiving:
        return 'Focus on overall health and wellness.';
    }
  }

  Widget _goalTile({
    required HealthGoal goal,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedGoal == goal;

    return InkWell(
      onTap: () => setState(() => _selectedGoal = goal),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.08)
              : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color:
                  selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () =>
                        context.go(AppRoutes.onboardingStep1),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Health Goal',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: custom.ProgressIndicator(
                currentStep: 2,
                totalSteps: 6,
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _goalTile(
                        goal: HealthGoal.weightLoss,
                        icon: Icons.trending_down,
                        title: 'Weight Loss',
                        subtitle: 'Reduce body weight',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.weightGain,
                        icon: Icons.trending_up,
                        title: 'Weight Gain',
                        subtitle: 'Increase body weight',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.maintainWeight,
                        icon: Icons.balance,
                        title: 'Maintain Weight',
                        subtitle: 'Stay at current weight',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.buildMuscle,
                        icon: Icons.fitness_center,
                        title: 'Build Muscle',
                        subtitle: 'Gain strength',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.fatLoss,
                        icon: Icons.trending_down_outlined,
                        title: 'Fat Loss',
                        subtitle: 'Lean body focus',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.improveStamina,
                        icon: Icons.favorite_outline,
                        title: 'Improve Stamina',
                        subtitle: 'Boost endurance',
                      ),
                      const SizedBox(height: 10),
                      _goalTile(
                        goal: HealthGoal.healthyLiving,
                        icon: Icons.spa_outlined,
                        title: 'Healthy Living',
                        subtitle: 'Overall wellness',
                      ),

                      if (_selectedGoal != null) ...[
                        const SizedBox(height: 24),

                        TextField(
                          controller: _targetWeightController,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                                  decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Target Weight (optional)',
                            suffixText: _isMetric ? 'kg' : 'lbs',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          _description(_selectedGoal!),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedGoal != null ? _next : null,
                  child: const Text('Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
