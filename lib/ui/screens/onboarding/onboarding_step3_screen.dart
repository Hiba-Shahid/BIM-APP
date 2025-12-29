import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import '../../../theme/app_colors.dart';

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
        }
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
    if (hours <= 1) return AppColors.textSecondary;
    if (hours <= 3) return AppColors.cardOrange;
    if (hours <= 6) return AppColors.primary;
    if (hours <= 10) return AppColors.secondary;
    return AppColors.tertiary;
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
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                      onPressed: () => context.go(AppRoutes.onboardingStep2),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Active level',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: custom.ProgressIndicator(
                currentStep: 3,
                totalSteps: 6,
              ),
            ),
            
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _getActivityColor(_activeHours).withOpacity(0.3),
                                  _getActivityColor(_activeHours).withOpacity(0.1),
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _getActivityColor(_activeHours),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _getActivityColor(_activeHours).withOpacity(0.4),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${_activeHours.toInt()}',
                                    style: const TextStyle(
                                      fontSize: 56,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    'hours',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: AppColors.textSecondary.withOpacity(0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  _getActivityColor(_activeHours).withOpacity(0.3),
                                  _getActivityColor(_activeHours).withOpacity(0.2),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _getActivityColor(_activeHours).withOpacity(0.5),
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              _getActivityLevel(_activeHours),
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 60),
                    
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: _getActivityColor(_activeHours),
                        inactiveTrackColor: AppColors.backgroundLight,
                        thumbColor: _getActivityColor(_activeHours),
                        overlayColor: _getActivityColor(_activeHours).withOpacity(0.3),
                        trackHeight: 8,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 16),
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
                    
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '0h',
                            style: TextStyle(
                              color: AppColors.textSecondary.withOpacity(0.6),
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '12h',
                            style: TextStyle(
                              color: AppColors.textSecondary.withOpacity(0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildActivityChip('Sedentary', AppColors.textSecondary, 0.5),
                        _buildActivityChip('Light', AppColors.cardOrange, 2.0),
                        _buildActivityChip('Moderate', AppColors.primary, 4.5),
                        _buildActivityChip('Intense', AppColors.secondary, 8.0),
                        _buildActivityChip('Athlete', AppColors.tertiary, 11.0),
                      ],
                    ),
                    
                    const Spacer(),
                  ],
                ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.cardBorder,
                          width: 1,
                        ),
                      ),
                      child: TextButton(
                        onPressed: () => context.go(AppRoutes.onboardingStep2),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Back',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.secondary,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: TextButton(
                        onPressed: _next,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Next',
                          style: TextStyle(
                            color: AppColors.textLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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

  Widget _buildActivityChip(String label, Color color, double hours) {
    final isSelected = _activeHours <= hours + 1.5 && _activeHours >= hours - 1.5;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeHours = hours;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [
                    color.withOpacity(0.4),
                    color.withOpacity(0.2),
                  ],
                )
              : null,
          color: isSelected ? null : AppColors.backgroundLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
