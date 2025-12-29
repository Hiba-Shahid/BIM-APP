import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import '../../../theme/app_colors.dart';

class OnboardingMedicalScreen extends StatefulWidget {
  const OnboardingMedicalScreen({super.key});

  @override
  State<OnboardingMedicalScreen> createState() =>
      _OnboardingMedicalScreenState();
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
  final _foodPreferencesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPreviousData();
  }

  Future<void> _loadPreviousData() async {
    await DataManager.instance.ensureInitialized();
    final result =
        await DataManager.instance.onboardingStore.getProgress('user_1');

    if (result.isSuccess && result.data != null) {
      final step = result.data!.steps['step_medical'];
      if (step?.data != null) {
        final data = step!.data!;
        setState(() {
          final conds = data['conditions'] as List<dynamic>?;
          if (conds != null) {
            _selectedConditions.addAll(conds.map((e) => e.toString()));
          }
          _pastController.text = data['past_medical_conditions'] ?? '';
          _allergiesController.text = data['allergies'] ?? '';
          _foodPreferencesController.text =
              data['food_preferences'] ?? '';
        });
      }
    }
  }

  @override
  void dispose() {
    _pastController.dispose();
    _allergiesController.dispose();
    _foodPreferencesController.dispose();
    super.dispose();
  }

  void _toggleCondition(String cond) {
    setState(() {
      if (cond == 'None') {
        _selectedConditions
          ..clear()
          ..add('None');
      } else {
        _selectedConditions.remove('None');
        _selectedConditions.contains(cond)
            ? _selectedConditions.remove(cond)
            : _selectedConditions.add(cond);
      }
    });
  }

  void _saveData() {
    DataManager.instance.onboardingStore.updateStep(
      'user_1',
      'step_medical',
      OnboardingStep(
        id: 'step_medical',
        title: 'Medical Background',
        description: 'Medical conditions, allergies & food preferences',
        type: OnboardingStepType.healthMetrics,
        isCompleted: true,
        data: {
          'conditions': _selectedConditions.toList(),
          'past_medical_conditions':
              _pastController.text.trim().isEmpty
                  ? null
                  : _pastController.text.trim(),
          'allergies': _allergiesController.text.trim().isEmpty
              ? null
              : _allergiesController.text.trim(),
          'food_preferences':
              _foodPreferencesController.text.trim().isEmpty
                  ? null
                  : _foodPreferencesController.text.trim(),
        },
      ),
    );
  }

  void _next() {
    _saveData();
    context.go(AppRoutes.onboardingSummary);
  }

  Widget _conditionTile(String cond) {
    final selected = _selectedConditions.contains(cond);

    return InkWell(
      onTap: () => _toggleCondition(cond),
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
            Expanded(
              child: Text(
                cond,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AppColors.primary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _inputBox({
    required TextEditingController controller,
    required String hint,
    int maxLines = 3,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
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
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Medical Background',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Existing medical conditions'),
                    const SizedBox(height: 12),

                    ..._conditions.map((c) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _conditionTile(c),
                        )),

                    const SizedBox(height: 24),
                    _sectionTitle('Past medical history (optional)'),
                    const SizedBox(height: 10),
                    _inputBox(
                      controller: _pastController,
                      hint: 'Surgeries, treatments, hospitalizations…',
                    ),

                    const SizedBox(height: 20),
                    _sectionTitle('Allergies (optional)'),
                    const SizedBox(height: 10),
                    _inputBox(
                      controller: _allergiesController,
                      hint: 'Food, medicine, environmental allergies…',
                    ),

                    const SizedBox(height: 20),
                    _sectionTitle('Food likes / dislikes (optional)'),
                    const SizedBox(height: 10),
                    _inputBox(
                      controller: _foodPreferencesController,
                      hint:
                          'e.g. Likes spicy food, dislikes dairy, vegetarian…',
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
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
