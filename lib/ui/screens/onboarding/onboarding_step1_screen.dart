import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../widgets/segmented_control.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';

class OnboardingStep1Screen extends StatefulWidget {
  const OnboardingStep1Screen({super.key});

  @override
  State<OnboardingStep1Screen> createState() => _OnboardingStep1ScreenState();
}

class _OnboardingStep1ScreenState extends State<OnboardingStep1Screen>
    with SingleTickerProviderStateMixin {
  final _firstNameController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  String? _selectedGender;
  DateTime? _dateOfBirth;
  bool _isMetric = true;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadPreviousData();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _dateOfBirthController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadPreviousData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult =
          await DataManager.instance.onboardingStore.getProgress('user_1');

      if (progressResult.isSuccess && progressResult.data != null) {
        final progress = progressResult.data!;
        final step1Data = progress.steps['step1'];

        if (step1Data != null && step1Data.data != null) {
          setState(() {
            _firstNameController.text =
                step1Data.data!['firstName'] ?? '';
            _selectedGender = step1Data.data!['gender'];
            _heightController.text =
                step1Data.data!['height']?.toString() ?? '';
            _weightController.text =
                step1Data.data!['weight']?.toString() ?? '';
            _isMetric = step1Data.data!['isMetric'] ?? true;

            final dobString = step1Data.data!['dateOfBirth'];
            if (dobString != null && dobString.isNotEmpty) {
              _dateOfBirth = DateTime.parse(dobString);
              _dateOfBirthController.text =
                  '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}';
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading onboarding data: $e');
    }
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'firstName': _firstNameController.text,
          'gender': _selectedGender,
          'dateOfBirth': _dateOfBirth?.toIso8601String(),
          'height': double.tryParse(_heightController.text),
          'weight': double.tryParse(_weightController.text),
          'isMetric': _isMetric,
        };

        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step1',
          OnboardingStep(
            id: 'step1',
            title: 'Personal Information',
            description: 'Basic profile information',
            type: OnboardingStepType.personalInfo,
            data: stepData,
            isCompleted: false,
          ),
        );
      });
    } catch (e) {
      debugPrint('Error saving onboarding data: $e');
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
        _dateOfBirthController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  void _next() {
    if (_firstNameController.text.isNotEmpty &&
        _selectedGender != null &&
        _dateOfBirth != null &&
        _heightController.text.isNotEmpty &&
        _weightController.text.isNotEmpty) {
      _saveData();
      context.go(AppRoutes.onboardingStep2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => context.go(AppRoutes.welcome),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Personal Info',
                      style: theme.textTheme.titleLarge,
                    ),
                  ],
                ),
              ),

              const Padding(
                padding: EdgeInsets.all(24),
                child: custom.ProgressIndicator(
                  currentStep: 1,
                  totalSteps: 6,
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 20),
                      Text(
                        'Let’s get to know you',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'We’ll create a personalized diet plan just for you',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 32),

                      _buildModernTextField(
                        controller: _firstNameController,
                        label: 'First Name',
                        hint: 'Enter your first name',
                        icon: Icons.person_outline,
                        theme: theme,
                      ),

                      const SizedBox(height: 20),

                      Text('Gender', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 12),
                      SegmentedControl<String>(
                        options: const [
                          SegmentedControlOption(
                              label: 'Male', value: 'male'),
                          SegmentedControlOption(
                              label: 'Female', value: 'female'),
                          SegmentedControlOption(
                              label: 'Other', value: 'other'),
                        ],
                        selectedValue: _selectedGender,
                        onChanged: (value) =>
                            setState(() => _selectedGender = value),
                      ),

                      const SizedBox(height: 20),

                      _buildModernTextField(
                        controller: _dateOfBirthController,
                        label: 'Date of Birth',
                        hint: 'DD/MM/YYYY',
                        icon: Icons.calendar_today_outlined,
                        theme: theme,
                        readOnly: true,
                        onTap: () => _selectDate(context),
                      ),

                      const SizedBox(height: 20),

                      Text('Measurement System',
                          style: theme.textTheme.labelLarge),
                      const SizedBox(height: 12),
                      SegmentedControl<bool>(
                        options: const [
                          SegmentedControlOption(
                              label: 'Metric (kg/cm)', value: true),
                          SegmentedControlOption(
                              label: 'Imperial (lbs/ft)', value: false),
                        ],
                        selectedValue: _isMetric,
                        onChanged: (value) =>
                            setState(() => _isMetric = value),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: _buildModernTextField(
                              controller: _heightController,
                              label: 'Height',
                              hint: _isMetric ? 'cm' : 'ft',
                              icon: Icons.height,
                              theme: theme,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildModernTextField(
                              controller: _weightController,
                              label: 'Weight',
                              hint: _isMetric ? 'kg' : 'lbs',
                              icon: Icons.monitor_weight_outlined,
                              theme: theme,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required ThemeData theme,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
