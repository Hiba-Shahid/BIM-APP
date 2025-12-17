import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/labeled_text_field.dart';
import '../../widgets/primary_button.dart';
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

class _OnboardingStep1ScreenState extends State<OnboardingStep1Screen> {
  final _firstNameController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  bool _isMetric = true;
  String? _selectedGender;
  DateTime? _dateOfBirth;
  String? _firstNameError;
  String? _dobError;
  String? _genderError;
  String? _heightError;
  String? _weightError;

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
        final step1Data = progress.steps['step1'];
        
        if (step1Data != null && step1Data.data != null) {
          setState(() {
            _firstNameController.text = step1Data.data!['firstName'] ?? '';
            final dobString = step1Data.data!['dateOfBirth'];
            if (dobString != null && dobString.isNotEmpty) {
              _dateOfBirth = DateTime.parse(dobString);
            }
            _selectedGender = step1Data.data!['gender'];
            _isMetric = step1Data.data!['isMetric'] ?? true;
            _heightController.text = step1Data.data!['height']?.toString() ?? '';
            _weightController.text = step1Data.data!['weight']?.toString() ?? '';
          });
        } else {
        }
      } else {
      }
    } catch (e) {
      print('Error loading onboarding data: $e');
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _validateFields() {
    setState(() {
      _firstNameError = _validateFirstName(_firstNameController.text);
      _dobError = _validateDob(_dateOfBirth);
      _genderError = _validateGender(_selectedGender);
      _heightError = _validateHeight(_heightController.text);
      _weightError = _validateWeight(_weightController.text);
    });
  }

  String? _validateFirstName(String value) {
    if (value.isEmpty) {
      return 'Please enter your first name';
    }
    return null;
  }

  String? _validateDob(DateTime? value) {
    if (value == null) {
      return 'Please select your date of birth';
    }
    
    final now = DateTime.now();
    final age = now.year - value.year - (now.month < value.month || (now.month == value.month && now.day < value.day) ? 1 : 0);
    
    if (age < 13) {
      return 'You must be at least 13 years old';
    }
    if (age > 120) {
      return 'Please enter a valid date of birth';
    }
    return null;
  }

  String? _validateGender(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select your gender';
    }
    return null;
  }

  String? _validateHeight(String value) {
    if (value.isEmpty) {
      return 'Please enter your height';
    }
    final height = double.tryParse(value);
    if (height == null) {
      return 'Please enter a valid number';
    }
    if (_isMetric) {
      if (height < 100 || height > 250) {
        return 'Height should be between 100-250 cm';
      }
    } else {
      if (height < 3 || height > 8) {
        return 'Height should be between 3-8 feet';
      }
    }
    return null;
  }

  String? _validateWeight(String value) {
    if (value.isEmpty) {
      return 'Please enter your weight';
    }
    final weight = double.tryParse(value);
    if (weight == null) {
      return 'Please enter a valid number';
    }
    if (_isMetric) {
      if (weight < 30 || weight > 300) {
        return 'Weight should be between 30-300 kg';
      }
    } else {
      if (weight < 60 || weight > 600) {
        return 'Weight should be between 60-600 lbs';
      }
    }
    return null;
  }

  bool get _isFormValid {
    return _firstNameError == null &&
        _dobError == null &&
        _genderError == null &&
        _heightError == null &&
        _weightError == null &&
        _firstNameController.text.isNotEmpty &&
        _dateOfBirth != null &&
        _selectedGender != null &&
        _heightController.text.isNotEmpty &&
        _weightController.text.isNotEmpty;
  }

  void _toggleUnits(bool isMetric) {
    setState(() {
      _isMetric = isMetric;
      // Re-validate with new units
      _heightError = _heightController.text.isEmpty ? null : _validateHeight(_heightController.text);
      _weightError = _weightController.text.isEmpty ? null : _validateWeight(_weightController.text);
    });
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'firstName': _firstNameController.text,
          'dateOfBirth': _dateOfBirth?.toIso8601String() ?? '',
          'gender': _selectedGender,
          'isMetric': _isMetric,
          'height': double.tryParse(_heightController.text) ?? 0,
          'weight': double.tryParse(_weightController.text) ?? 0,
        };
        
        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step1',
          OnboardingStep(
            id: 'step1',
            title: 'Personal Info',
            description: 'Enter your personal information',
            type: OnboardingStepType.personalInfo,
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
    _validateFields();
    if (_isFormValid) {
      _saveData();
      context.go(AppRoutes.onboardingStep2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text("Let's personalize"),
        leading: context.canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.pop(),
              )
            : null,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 1,
                totalSteps: 7,
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),

                    // First Name Field
                    LabeledTextField(
                      label: 'First Name',
                      hintText: 'Enter your first name',
                      leadingIcon: Icons.person_outline,
                      controller: _firstNameController,
                      errorText: _firstNameError,
                      keyboardType: TextInputType.name,
                      onChanged: (value) {
                        if (_firstNameError != null) {
                          setState(() {
                            _firstNameError = _validateFirstName(value);
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 24),

                    // Date of Birth Field
                    Text(
                      'Date of Birth',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final initialDate = _dateOfBirth ?? DateTime.now().subtract(const Duration(days: 365 * 20));
                        final firstDate = DateTime(1900);
                        final lastDate = DateTime.now().subtract(const Duration(days: 365 * 13));
                        
                        final selectedDate = await showDatePicker(
                          context: context,
                          initialDate: initialDate,
                          firstDate: firstDate,
                          lastDate: lastDate,
                        );
                        
                        if (selectedDate != null) {
                          setState(() {
                            _dateOfBirth = selectedDate;
                            _dobError = _validateDob(_dateOfBirth);
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _dobError != null ? theme.colorScheme.error : theme.colorScheme.outline,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              color: theme.colorScheme.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _dateOfBirth != null
                                    ? '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}'
                                    : 'Select your date of birth',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: _dateOfBirth != null
                                      ? theme.colorScheme.onSurface
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_dobError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _dobError!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Gender Selection
                    Text(
                      'Gender',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SegmentedControl<String>(
                      options: const [
                        SegmentedControlOption(label: 'Male', value: 'Male'),
                        SegmentedControlOption(label: 'Female', value: 'Female'),
                        SegmentedControlOption(label: 'Other', value: 'Other'),
                      ],
                      selectedValue: _selectedGender,
                      onChanged: (value) {
                        setState(() {
                          _selectedGender = value;
                          _genderError = _validateGender(value);
                        });
                      },
                    ),
                    if (_genderError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _genderError!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Units Toggle
                    Text(
                      'Units',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    SegmentedControl<bool>(
                      options: const [
                        SegmentedControlOption(label: 'Metric', value: true),
                        SegmentedControlOption(label: 'Imperial', value: false),
                      ],
                      selectedValue: _isMetric,
                      onChanged: _toggleUnits,
                    ),

                    const SizedBox(height: 24),

                    // Height Field
                    LabeledTextField(
                      label: 'Height',
                      hintText: _isMetric
                          ? 'Enter height in cm'
                          : 'Enter height in feet',
                      leadingIcon: Icons.height,
                      suffixText: _isMetric ? 'cm' : 'ft',
                      controller: _heightController,
                      errorText: _heightError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}')),
                      ],
                      onChanged: (value) {
                        if (_heightError != null) {
                          setState(() {
                            _heightError = _validateHeight(value);
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 24),

                    // Weight Field
                    LabeledTextField(
                      label: 'Weight',
                      hintText: _isMetric
                          ? 'Enter weight in kg'
                          : 'Enter weight in lbs',
                      leadingIcon: Icons.monitor_weight_outlined,
                      suffixText: _isMetric ? 'kg' : 'lbs',
                      controller: _weightController,
                      errorText: _weightError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}')),
                      ],
                      onChanged: (value) {
                        if (_weightError != null) {
                          setState(() {
                            _weightError = _validateWeight(value);
                          });
                        }
                      },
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
                      onPressed: () => context.go(AppRoutes.welcome),
                      type: ButtonType.text,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: PrimaryButton(
                      text: 'Next',
                      onPressed: _isFormValid ? _next : null,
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
