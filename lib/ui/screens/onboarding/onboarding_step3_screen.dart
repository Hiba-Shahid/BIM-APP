import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';

class OnboardingStep3Screen extends StatefulWidget {
  const OnboardingStep3Screen({super.key});

  @override
  State<OnboardingStep3Screen> createState() => _OnboardingStep3ScreenState();
}

class _OnboardingStep3ScreenState extends State<OnboardingStep3Screen> {
  double _activeHours = 2.0;

  @override
  void initState() {
    super.initState();
    _loadPreviousData();
  }

  Future<void> _loadPreviousData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult = await DataManager.instance.onboardingStore.getProgress('user_1');
      
      if (progressResult.isSuccess && progressResult.data != null) {
        final progress = progressResult.data!;
        final step3Data = progress.steps['step3'];
        
        if (step3Data != null && step3Data.data != null) {
          setState(() {
            _activeHours = step3Data.data!['activeHours'] ?? 2.0;
          });
        } else {
        }
      } else {
      }
    } catch (e) {
      print('Error loading onboarding data: $e');
    }
  }

  String _getActivityLevel(double hours) {
    if (hours <= 1) return 'Sedentary';
    if (hours <= 3) return 'Light';
    if (hours <= 6) return 'Moderate';
    if (hours <= 10) return 'Intense';
    return 'Athlete';
  }

  Color _getActivityColor(double hours) {
    final theme = Theme.of(context);
    if (hours <= 1) return Colors.grey;
    if (hours <= 3) return Colors.orange;
    if (hours <= 6) return theme.colorScheme.primary;
    if (hours <= 10) return Colors.green;
    return Colors.purple;
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {'activeHours': _activeHours};
        
        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step3',
          OnboardingStep(
            id: 'step3',
            title: 'Activity Level',
            description: 'Select your activity level',
            type: OnboardingStepType.healthMetrics,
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
    _saveData();
    context.go(AppRoutes.onboardingStep4);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Active level'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.onboardingStep2),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 3,
                totalSteps: 7,
              ),
            ),
            
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    
                    // Activity Hours Display
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: _getActivityColor(_activeHours).withOpacity(0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _getActivityColor(_activeHours),
                                width: 3,
                              ),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${_activeHours.toInt()}',
                                    style: theme.textTheme.headlineLarge?.copyWith(
                                      color: _getActivityColor(_activeHours),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'hours',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: _getActivityColor(_activeHours),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: _getActivityColor(_activeHours).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getActivityColor(_activeHours).withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              _getActivityLevel(_activeHours),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: _getActivityColor(_activeHours),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 60),
                    
                    // Slider
                    SliderTheme(
                      data: theme.sliderTheme.copyWith(
                        activeTrackColor: _getActivityColor(_activeHours),
                        thumbColor: _getActivityColor(_activeHours),
                        overlayColor: _getActivityColor(_activeHours).withOpacity(0.2),
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
                      ),
                      child: Slider(
                        value: _activeHours,
                        min: 0,
                        max: 12,
                        divisions: 24,
                        onChanged: (value) {
                          setState(() {
                            _activeHours = value;
                          });
                        },
                      ),
                    ),
                    
                    // Slider labels
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '0h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '12h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Activity level chips
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                        children: [
                        _buildActivityChip('Sedentary', Colors.grey, 0.5),
                        _buildActivityChip('Light', Colors.orange, 2.0),
                        _buildActivityChip('Moderate', theme.colorScheme.primary, 4.5),
                        _buildActivityChip('Intense', Colors.green, 8.0),
                        _buildActivityChip('Athlete', Colors.purple, 11.0),
                      ],
                    ),
                    
                    const Spacer(),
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
                      onPressed: () => context.go(AppRoutes.onboardingStep2),
                      type: ButtonType.text,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      text: 'Next',
                      onPressed: _next,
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

  Widget _buildActivityChip(String label, Color color, double hours) {
    final theme = Theme.of(context);
    final isSelected = _activeHours <= hours + 1.5 && _activeHours >= hours - 1.5;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeHours = hours;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : theme.colorScheme.outline.withOpacity(0.3),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isSelected ? color : theme.colorScheme.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}