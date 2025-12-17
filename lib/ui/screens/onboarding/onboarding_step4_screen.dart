import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../widgets/segmented_control.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';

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
        } else {
        }
      } else {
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
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Diet type'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.onboardingStep3),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 4,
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
                    
                    // Diet type illustration
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.restaurant_menu,
                          size: 48,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Diet type selection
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
                    
                    // Helper text
                    Text(
                      'You can change this later in your profile settings',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Diet type descriptions
                    if (_selectedDietType != null) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _selectedDietType == DietType.vegetarian
                                  ? Icons.eco
                                  : Icons.restaurant,
                              size: 32,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedDietType == DietType.vegetarian
                                  ? 'Vegetarian'
                                  : 'Non-Vegetarian',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _selectedDietType == DietType.vegetarian
                                  ? 'Your meal plans will include plant-based foods, dairy, and eggs'
                                  : 'Your meal plans will include all food types including meat and seafood',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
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
            
            // Bottom buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: 'Back',
                      onPressed: () => context.go(AppRoutes.onboardingStep3),
                      type: ButtonType.text,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      text: 'Next',
                      onPressed: _selectedDietType != null ? _next : null,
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