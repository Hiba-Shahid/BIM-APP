import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/summary_tile.dart';
import '../../../router/app_routes.dart';
import '../../../utils/preferences_helper.dart';
import '../../../data/data_manager.dart';
import '../../../models/user_profile.dart';
import '../../../services/user_profile_service.dart';

class OnboardingSummaryScreen extends StatefulWidget {
  const OnboardingSummaryScreen({super.key});

  @override
  State<OnboardingSummaryScreen> createState() =>
      _OnboardingSummaryScreenState();
}

class _OnboardingSummaryScreenState extends State<OnboardingSummaryScreen> {
  bool _isLoading = false;
  bool _isDataLoading = true;
  
  String _firstName = '';
  DateTime? _dateOfBirth;
  String _gender = '';
  String _height = '';
  String _weight = '';
  bool _isMetric = true;
  
  String _healthGoal = '';
  
  String _activeHours = '';
  
  String _dietType = '';
  
  String _country = '';
  String? _province;
  String? _city;
  String? _region;
  
  List<String> _medicalConditions = [];
  String? _allergies;
  String? _pastMedicalConditions;

  @override
  void initState() {
    super.initState();
    _loadOnboardingData();
  }

  Future<void> _loadOnboardingData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult = await DataManager.instance.onboardingStore.getProgress('user_1');
      
      if (progressResult.isSuccess && progressResult.data != null) {
        final progress = progressResult.data!;
        
        final step1 = progress.steps['step1'];
        if (step1?.data != null) {
          _firstName = step1!.data!['firstName'] ?? '';
          final dobString = step1.data!['dateOfBirth'];
          if (dobString != null && dobString.isNotEmpty) {
            _dateOfBirth = DateTime.parse(dobString);
          }
          _gender = step1.data!['gender'] ?? '';
          _height = step1.data!['height']?.toString() ?? '';
          _weight = step1.data!['weight']?.toString() ?? '';
          _isMetric = step1.data!['isMetric'] ?? true;
        }
        
        final step2 = progress.steps['step2'];
        if (step2?.data != null) {
          _healthGoal = step2!.data!['goal'] ?? '';
        }
        
        final step3 = progress.steps['step3'];
        if (step3?.data != null) {
          final hours = step3!.data!['activeHours']?.toString() ?? '2.0';
          _activeHours = hours;
        }
        
        final step4 = progress.steps['step4'];
        if (step4?.data != null) {
          _dietType = step4!.data!['dietType'] ?? '';
        }
        
        final step5 = progress.steps['step5'];
        if (step5?.data != null) {
          _country = step5!.data!['country'] ?? '';
          _province = step5.data!['province'];
          _city = step5.data!['city'];
          _region = step5.data!['region'];
        }

        final medical = progress.steps['step_medical'];
        if (medical?.data != null) {
          final conditions = medical!.data!['conditions'];
          _medicalConditions = conditions != null ? List<String>.from(conditions) : [];
          _allergies = medical.data!['allergies'];
          _pastMedicalConditions = medical.data!['past_medical_conditions'];
        }
        
        setState(() => _isDataLoading = false);
      } else {
        setState(() => _isDataLoading = false);
      }
    } catch (e) {
      print('Error loading onboarding data: $e');
      setState(() => _isDataLoading = false);
    }
  }

  String _getActivityLevelDescription(double hours) {
    if (hours <= 1) return 'Sedentary';
    if (hours <= 3) return 'Light activity';
    if (hours <= 6) return 'Moderate activity';
    return 'Very active';
  }

  String _getFormattedPersonalInfo() {
    final unit = _isMetric ? 'kg' : 'lbs';
    final heightUnitStr = _isMetric ? 'cm' : 'ft';
    final unitType = _isMetric ? 'Metric' : 'Imperial';
    return '$_firstName • $_height $heightUnitStr • $_weight $unit ($unitType)';
  }

  void _editPersonalInfo() {
    context.go(AppRoutes.onboardingStep1);
  }

  void _editGoal() {
    context.go(AppRoutes.onboardingStep2);
  }

  void _editActivity() {
    context.go(AppRoutes.onboardingStep3);
  }

  void _editDiet() {
    context.go(AppRoutes.onboardingStep4);
  }

  void _editLocation() {
    context.go(AppRoutes.onboardingStep5);
  }

  void _confirmAndFinish() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('login_email') ?? '';

      final profile = UserProfile(
        id: 'user_1',
        name: _firstName,
        email: email,
        username: _firstName.toLowerCase(),
        dateOfBirth: _dateOfBirth,
        height: double.tryParse(_height) ?? 175.0,
        weight: double.tryParse(_weight) ?? 75.0,
        preferredHeightUnit: _isMetric ? HeightUnit.cm : HeightUnit.ft,
        preferredWeightUnit: _isMetric ? WeightUnit.kg : WeightUnit.lbs,
        dietType: _parseDietType(_dietType),
      );

      final profileService = UserProfileService();
      await profileService.saveLocalProfile(profile);

      await PreferencesHelper.setFirstTimeUserComplete();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile saved successfully!'),
            backgroundColor: const Color(0xFF6B9F8F),
            behavior: SnackBarBehavior.floating,
          ),
        );

        context.go(
          AppRoutes.aiDietPlan,
          extra: {
            'profile': profile,
            'healthGoal': _healthGoal,
            'targetWeight': double.tryParse(_weight),
            'activityLevel': _getActivityLevelDescription(double.tryParse(_activeHours) ?? 7.0),
            'country': _country,
            'province': _province,
            'city': _city,
            'region': _region,
            'medicalConditions': _medicalConditions,
            'allergies': _allergies,
            'pastMedicalConditions': _pastMedicalConditions,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  DietType _parseDietType(String dietTypeStr) {
    if (dietTypeStr.isEmpty) return DietType.regular;
    
    switch (dietTypeStr.toLowerCase()) {
      case 'vegetarian':
        return DietType.vegetarian;
      default:
        return DietType.regular;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Review your setup',
                      style: TextStyle(
                        color: Color(0xFF2D5A4D),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SummaryTile(
                      title: 'Personal Information',
                      value: _getFormattedPersonalInfo(),
                      icon: Icons.person_outline,
                      onEdit: _editPersonalInfo,
                    ),

                    const SizedBox(height: 16),

                    SummaryTile(
                      title: 'Health Goal',
                      value: _healthGoal.isEmpty ? 'Not set' : _healthGoal[0].toUpperCase() + _healthGoal.substring(1),
                      icon: Icons.trending_down,
                      onEdit: _editGoal,
                    ),

                    const SizedBox(height: 16),

                    SummaryTile(
                      title: 'Active Hours',
                      value: _activeHours.isEmpty ? 'Not set' : '$_activeHours hours per day (${_getActivityLevelDescription(double.tryParse(_activeHours) ?? 2.0)})',
                      icon: Icons.fitness_center,
                      onEdit: _editActivity,
                    ),

                    const SizedBox(height: 16),

                    SummaryTile(
                      title: 'Diet Type',
                      value: _dietType.isEmpty ? 'Not set' : _dietType == 'vegetarian' ? 'Vegetarian' : 'Non-Vegetarian',
                      icon: Icons.restaurant,
                      onEdit: _editDiet,
                    ),

                    const SizedBox(height: 16),

                    SummaryTile(
                      title: 'Location',
                      value: _country.isEmpty ? 'Not set' : '🌍 $_country',
                      icon: Icons.location_on_outlined,
                      onEdit: _editLocation,
                    ),

                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5DE).withOpacity(0.5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF6B9F8F),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2D5A4D).withOpacity(0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF6B9F8F),
                                  Color(0xFF4A7C6D),
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.celebration,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'You\'re all set!',
                            style: TextStyle(
                              color: Color(0xFF2D5A4D),
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Your personalized BIM experience is ready. We\'ll help you achieve your health goals with smart meal recommendations.',
                            style: TextStyle(
                              color: Color(0xFF4A7C6D),
                              fontSize: 15,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom buttons
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  PrimaryButton(
                    text: 'Confirm & Finish',
                    onPressed: _confirmAndFinish,
                    isLoading: _isLoading,
                    type: ButtonType.filled,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    text: 'Make Changes',
                    onPressed: () => context.pop(),
                    type: ButtonType.text,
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
