import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';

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
  bool _isMetric = true; // default, will load from step1 if available

  @override
  void dispose() {
    _targetWeightController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadPreviousData();
  }

  Future<void> _loadPreviousData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult =
          await DataManager.instance.onboardingStore.getProgress('user_1');

      if (progressResult.isSuccess && progressResult.data != null) {
        final progress = progressResult.data!;
        final step2Data = progress.steps['step2'];

        if (step2Data != null && step2Data.data != null) {
          setState(() {
            final goalStr = step2Data.data!['goal'];
            if (goalStr != null) {
              _selectedGoal = HealthGoal.values.firstWhere(
                (e) => e.toString() == 'HealthGoal.$goalStr',
                orElse: () => HealthGoal.weightLoss,
              );
            }
            final targetWeight = step2Data.data!['targetWeight'];
            if (targetWeight != null) {
              _targetWeightController.text = targetWeight.toString();
            }
            // Try to read unit preference from step1 data
            final step1 = progress.steps['step1'];
            if (step1?.data != null) {
              final isMetricVal = step1!.data!['isMetric'];
              if (isMetricVal != null) {
                _isMetric = isMetricVal as bool;
              }
            }
          });
        } else {}
      } else {}
    } catch (e) {
      print('Error loading onboarding data: $e');
    }
  }

  String _getGoalDescription(HealthGoal goal) {
    switch (goal) {
      case HealthGoal.weightLoss:
        return 'Weight Loss - Reduce body weight through healthy nutrition';
      case HealthGoal.weightGain:
        return 'Weight Gain - Gain muscle mass and increase healthy weight';
      case HealthGoal.maintainWeight:
        return 'Maintain Weight - Keep current weight with balanced nutrition';
      case HealthGoal.buildMuscle:
        return 'Build Muscle - Focus on muscle growth and strength training';
      case HealthGoal.fatLoss:
        return 'Fat Loss / Lean Body - Reduce fat while maintaining muscle';
      case HealthGoal.improveStamina:
        return 'Improve Stamina - Enhance endurance and cardiovascular fitness';
      case HealthGoal.healthyLiving:
        return 'Healthy Living - General wellness and balanced nutrition';
    }
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'goal': _selectedGoal.toString().split('.').last,
          'targetWeight': _targetWeightController.text.isNotEmpty
              ? double.tryParse(_targetWeightController.text)
              : null,
        };

        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step2',
          OnboardingStep(
            id: 'step2',
            title: 'Health Goal',
            description: 'Select your health goal',
            type: OnboardingStepType.goals,
            data: stepData,
            isCompleted: false,
          ),
        );
      });
    } catch (e) {
      print('Error saving onboarding data: $e');
    }
  }

  void _next() {
    if (_selectedGoal != null) {
      _saveData();
      context.go(AppRoutes.onboardingStep3);
    }
  }

  Widget _buildGoalCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required HealthGoal goal,
  }) {
    final theme = Theme.of(context);
    final isSelected = _selectedGoal == goal;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGoal = goal;
        });
      },
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : theme.colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.primary.withOpacity(0.2)
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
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
        title: const Text('What do you want to achieve?'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.onboardingStep1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 2,
                totalSteps: 7,
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),

                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.95,
                            children: [
                              _buildGoalCard(
                                title: 'Weight Loss',
                                subtitle: 'Reduce weight',
                                icon: Icons.trending_down,
                                goal: HealthGoal.weightLoss,
                              ),
                              _buildGoalCard(
                                title: 'Weight Gain',
                                subtitle: 'Increase weight',
                                icon: Icons.trending_up,
                                goal: HealthGoal.weightGain,
                              ),
                              _buildGoalCard(
                                title: 'Maintain',
                                subtitle: 'Keep weight',
                                icon: Icons.balance,
                                goal: HealthGoal.maintainWeight,
                              ),
                              _buildGoalCard(
                                title: 'Build Muscle',
                                subtitle: 'Muscle growth',
                                icon: Icons.fitness_center,
                                goal: HealthGoal.buildMuscle,
                              ),
                              _buildGoalCard(
                                title: 'Fat Loss',
                                subtitle: 'Lean body',
                                icon: Icons.trending_down_outlined,
                                goal: HealthGoal.fatLoss,
                              ),
                              _buildGoalCard(
                                title: 'Stamina',
                                subtitle: 'Endurance',
                                icon: Icons.favorite_outline,
                                goal: HealthGoal.improveStamina,
                              ),
                              _buildGoalCard(
                                title: 'Wellness',
                                subtitle: 'General health',
                                icon: Icons.spa_outlined,
                                goal: HealthGoal.healthyLiving,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Target Weight Field (ask after any goal selection)
                    if (_selectedGoal != null) ...[
                      Text(
                        'Target Weight (Optional)',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _targetWeightController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          hintText: 'Enter your target weight (optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(Icons.monitor_weight_outlined),
                          suffixText: _isMetric ? 'kg' : 'lbs',
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    const SizedBox(height: 4),

                    // Helper text for selected goal
                    if (_selectedGoal != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          _getGoalDescription(_selectedGoal!),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // Bottom buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: 'Back',
                      onPressed: () => context.go(AppRoutes.onboardingStep1),
                      type: ButtonType.text,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      text: 'Next',
                      onPressed: _selectedGoal != null ? _next : null,
                      type: ButtonType.filled,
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
}
