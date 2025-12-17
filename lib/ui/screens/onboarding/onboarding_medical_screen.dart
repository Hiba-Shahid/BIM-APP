import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';

class OnboardingMedicalScreen extends StatefulWidget {
  const OnboardingMedicalScreen({super.key});

  @override
  State<OnboardingMedicalScreen> createState() => _OnboardingMedicalScreenState();
}

class _OnboardingMedicalScreenState extends State<OnboardingMedicalScreen> {
  final List<String> _conditions = [
    'Diabetes',
    'Hypertension',
    'Thyroid',
    'PCOS',
    'Kidney issues',
    'Heart disease',
    'Uric acid issues',
    'Cholesterol',
    'GERD / acidity',
    'None',
  ];

  final Set<String> _selectedConditions = {};
  final _pastController = TextEditingController();
  final _allergiesController = TextEditingController();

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
        final step = progress.steps['step_medical'];
        if (step != null && step.data != null) {
          final data = step.data!;
          final List<dynamic>? conds = data['conditions'];
          if (conds != null) {
            setState(() {
              _selectedConditions.addAll(conds.map((e) => e.toString()));
            });
          }

          setState(() {
            _pastController.text = data['past_medical_conditions'] ?? '';
            _allergiesController.text = data['allergies'] ?? '';
          });
        }
      }
    } catch (e) {
      // ignore load errors for now
    }
  }

  @override
  void dispose() {
    _pastController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  void _toggleCondition(String cond) {
    setState(() {
      if (cond == 'None') {
        if (_selectedConditions.contains('None')) {
          _selectedConditions.remove('None');
        } else {
          _selectedConditions.clear();
          _selectedConditions.add('None');
        }
      } else {
        _selectedConditions.remove('None');
        if (_selectedConditions.contains(cond)) {
          _selectedConditions.remove(cond);
        } else {
          _selectedConditions.add(cond);
        }
      }
    });
  }

  bool get _canProceed => true; // medical info is optional in itself

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'conditions': _selectedConditions.toList(),
          'past_medical_conditions': _pastController.text.trim().isEmpty
              ? null
              : _pastController.text.trim(),
          'allergies': _allergiesController.text.trim().isEmpty
              ? null
              : _allergiesController.text.trim(),
        };

        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step_medical',
          OnboardingStep(
            id: 'step_medical',
            title: 'Medical Background',
            description: 'Tell us about any medical conditions and allergies',
            type: OnboardingStepType.healthMetrics,
            data: stepData,
            isCompleted: true,
          ),
        );
      });
    } catch (e) {
      // ignore for now
    }
  }

  void _next() {
    _saveData();
    context.go(AppRoutes.onboardingStep6);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Medical Background'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.onboardingStep5),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 6,
                totalSteps: 7,
              ),
            ),
            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Do you currently have any of the following conditions?',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _conditions.map((cond) {
                        final selected = _selectedConditions.contains(cond);
                        return ChoiceChip(
                          label: Text(cond),
                          selected: selected,
                          onSelected: (_) => _toggleCondition(cond),
                          selectedColor: theme.colorScheme.primary.withOpacity(0.12),
                          backgroundColor: theme.colorScheme.surface,
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 18),

                    Text(
                      'Past medical conditions (optional)',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _pastController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe past conditions, surgeries, etc. (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Allergies',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _allergiesController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'e.g. nuts, dairy, gluten, eggs (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Why needed?',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'We use this information to avoid suggesting foods that could be harmful or trigger allergies in your diet plan.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Fixed buttons at bottom
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: 'Back',
                      onPressed: () => context.go(AppRoutes.onboardingStep5),
                      type: ButtonType.text,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      text: 'Next',
                      onPressed: _canProceed ? _next : null,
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
