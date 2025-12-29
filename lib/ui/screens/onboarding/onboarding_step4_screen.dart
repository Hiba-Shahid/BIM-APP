import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../widgets/segmented_control.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import '../../../theme/app_colors.dart';

enum DietType { vegetarian, nonVegetarian }

class OnboardingStep4Screen extends StatefulWidget {
  const OnboardingStep4Screen({super.key});

  @override
  State<OnboardingStep4Screen> createState() => _OnboardingStep4ScreenState();
}

class _OnboardingStep4ScreenState extends State<OnboardingStep4Screen> {
  DietType? _selectedDietType;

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
        final step4Data = progress.steps['step4'];
        
        if (step4Data != null && step4Data.data != null) {
          setState(() {
            final dietStr = step4Data.data!['dietType'];
            if (dietStr != null) {
              _selectedDietType = DietType.values.firstWhere(
                (e) => e.toString() == 'DietType.$dietStr',
                orElse: () => DietType.nonVegetarian,
              );
            }
          });
        }
      }
    } catch (e) {
      print('Error loading onboarding data: $e');
    }
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'dietType': _selectedDietType.toString().split('.').last,
        };
        
        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step4',
          OnboardingStep(
            id: 'step4',
            title: 'Diet Type',
            description: 'Select your diet type',
            type: OnboardingStepType.preferences,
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
    if (_selectedDietType != null) {
      _saveData();
      context.go(AppRoutes.onboardingStep5);
    }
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
                      onPressed: () => context.go(AppRoutes.onboardingStep3),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Diet type',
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
                currentStep: 4,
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
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withOpacity(0.3),
                              AppColors.secondary.withOpacity(0.2),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.5),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 30,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          size: 64,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    SegmentedControl<DietType>(
                      options: const [
                        SegmentedControlOption(label: 'Veg', value: DietType.vegetarian),
                        SegmentedControlOption(label: 'Non-Veg', value: DietType.nonVegetarian),
                      ],
                      selectedValue: _selectedDietType,
                      onChanged: (value) {
                        setState(() {
                          _selectedDietType = value;
                        });
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    Text(
                      'You can change this later in your profile settings',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    
                    const SizedBox(height: 40),
                    
                    if (_selectedDietType != null) ...[
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.secondary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                _selectedDietType == DietType.vegetarian
                                    ? Icons.eco
                                    : Icons.restaurant,
                                size: 32,
                                color: AppColors.textLight,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedDietType == DietType.vegetarian
                                  ? 'Vegetarian'
                                  : 'Non-Vegetarian',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedDietType == DietType.vegetarian
                                  ? 'Your meal plans will include plant-based foods, dairy, and eggs'
                                  : 'Your meal plans will include all food types including meat and seafood',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                    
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
                        onPressed: () => context.go(AppRoutes.onboardingStep3),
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
                        gradient: _selectedDietType != null
                            ? const LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.secondary,
                                ],
                              )
                            : null,
                        color: _selectedDietType == null
                            ? AppColors.backgroundLight
                            : null,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _selectedDietType != null
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.4),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ]
                            : null,
                      ),
                      child: TextButton(
                        onPressed: _selectedDietType != null ? _next : null,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Next',
                          style: TextStyle(
                            color: _selectedDietType != null ? AppColors.textLight : AppColors.textSecondary,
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
}
