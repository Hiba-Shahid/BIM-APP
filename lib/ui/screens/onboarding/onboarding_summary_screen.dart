import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/summary_tile.dart';
import '../../widgets/weather_card.dart';
import '../../../router/app_routes.dart';
import '../../../utils/preferences_helper.dart';
import '../../../data/data_manager.dart';
import '../../../models/user_profile.dart';
import '../../../services/user_profile_service.dart';
import '../../../services/weather_service.dart';

class OnboardingSummaryScreen extends StatefulWidget {
  const OnboardingSummaryScreen({super.key});

  @override
  State<OnboardingSummaryScreen> createState() =>
      _OnboardingSummaryScreenState();
}

class _OnboardingSummaryScreenState extends State<OnboardingSummaryScreen> {
  bool _isLoading = false;
  bool _isDataLoading = true;
  
  // Step 1 data
  String _firstName = '';
  DateTime? _dateOfBirth;
  String _gender = '';
  String _height = '';
  String _weight = '';
  bool _isMetric = true;
  
  // Step 2 data
  String _healthGoal = '';
  
  // Step 3 data
  String _activeHours = '';
  
  // Step 4 data
  String _dietType = '';
  
  // Step 5 data
  String _country = '';
  String? _province;
  String? _city;
  String? _region;

  // Step 6 / weather data
  bool _useWeatherForMeals = true;
  double? _latitude;
  double? _longitude;
  String _temperature = '--';
  String _condition = 'Fetching weather...';
  String _feelsLike = '--';
  IconData _weatherIcon = Icons.wb_cloudy;
  
  // Medical data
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
        
        // Load Step 1 data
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
        
        // Load Step 2 data
        final step2 = progress.steps['step2'];
        if (step2?.data != null) {
          _healthGoal = step2!.data!['goal'] ?? '';
        }
        
        // Load Step 3 data
        final step3 = progress.steps['step3'];
        if (step3?.data != null) {
          final hours = step3!.data!['activeHours']?.toString() ?? '2.0';
          _activeHours = hours;
        }
        
        // Load Step 4 data
        final step4 = progress.steps['step4'];
        if (step4?.data != null) {
          _dietType = step4!.data!['dietType'] ?? '';
        }
        
        // Load Step 5 data (location + coordinates)
        final step5 = progress.steps['step5'];
        if (step5?.data != null) {
          _country = step5!.data!['country'] ?? '';
          _province = step5.data!['province'];
          _city = step5.data!['city'];
          _region = step5.data!['region'];
          _latitude = step5.data!['latitude'] as double?;
          _longitude = step5.data!['longitude'] as double?;
        }

        // Load Step 6 data (weather preference)
        final step6 = progress.steps['step6'];
        if (step6?.data != null) {
          _useWeatherForMeals = step6!.data!['useWeatherForMeals'] ?? true;
        }

        // If we have coordinates and user wants weather-based meals, fetch weather
        if (_useWeatherForMeals && _latitude != null && _longitude != null) {
          await _loadWeather();
        }

        // Load Medical data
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

  Future<void> _loadWeather() async {
    try {
      final weather = await WeatherService.fetchCurrentWeather(
        latitude: _latitude!,
        longitude: _longitude!,
      );

      setState(() {
        _temperature = '${weather['temperature']}°C';
        _feelsLike = '${weather['temperature']}°C';
        _condition = _mapWeatherCode(weather['weathercode'] as int);
        _weatherIcon = _mapWeatherIcon(weather['weathercode'] as int);
      });
    } catch (e) {
      debugPrint('Weather API error (summary): $e');
      setState(() {
        _condition = 'Unable to fetch weather';
        _weatherIcon = Icons.error;
      });
    }
  }

  String _mapWeatherCode(int code) {
    if (code >= 0 && code <= 3) return 'Clear';
    if (code >= 45 && code <= 48) return 'Fog';
    if (code >= 51 && code <= 67) return 'Rain';
    if (code >= 71 && code <= 77) return 'Snow';
    if (code >= 80 && code <= 82) return 'Showers';
    if (code >= 95) return 'Thunderstorm';
    return 'Unknown';
  }

  IconData _mapWeatherIcon(int code) {
    if (code >= 0 && code <= 3) return Icons.wb_sunny;
    if (code >= 45 && code <= 48) return Icons.cloud;
    if (code >= 51 && code <= 67) return Icons.grain;
    if (code >= 71 && code <= 77) return Icons.ac_unit;
    if (code >= 80 && code <= 82) return Icons.beach_access;
    if (code >= 95) return Icons.flash_on;
    return Icons.wb_cloudy;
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

  void _editWeather() {
    context.go(AppRoutes.onboardingStep6);
  }

  void _confirmAndFinish() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Retrieve email from SharedPreferences (saved during login)
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('login_email') ?? '';

      // Create UserProfile from onboarding data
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

      // Save profile using UserProfileService
      final profileService = UserProfileService();
      await profileService.saveLocalProfile(profile);

      // Mark first-time user setup as complete
      await PreferencesHelper.setFirstTimeUserComplete();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile saved successfully!'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Navigate to AI Diet Plan with all user data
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
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Parse diet type string to DietType enum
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
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Review your setup'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Personal Information
                    SummaryTile(
                      title: 'Personal Information',
                      value: _getFormattedPersonalInfo(),
                      icon: Icons.person_outline,
                      onEdit: _editPersonalInfo,
                    ),

                    const SizedBox(height: 16),

                    // Health Goal
                    SummaryTile(
                      title: 'Health Goal',
                      value: _healthGoal.isEmpty ? 'Not set' : _healthGoal[0].toUpperCase() + _healthGoal.substring(1),
                      icon: Icons.trending_down,
                      onEdit: _editGoal,
                    ),

                    const SizedBox(height: 16),

                    // Active Hours
                    SummaryTile(
                      title: 'Active Hours',
                      value: _activeHours.isEmpty ? 'Not set' : '$_activeHours hours per day (${_getActivityLevelDescription(double.tryParse(_activeHours) ?? 2.0)})',
                      icon: Icons.fitness_center,
                      onEdit: _editActivity,
                    ),

                    const SizedBox(height: 16),

                    // Diet Type
                    SummaryTile(
                      title: 'Diet Type',
                      value: _dietType.isEmpty ? 'Not set' : _dietType == 'vegetarian' ? 'Vegetarian' : 'Non-Vegetarian',
                      icon: Icons.restaurant,
                      onEdit: _editDiet,
                    ),

                    const SizedBox(height: 16),

                    // Location
                    SummaryTile(
                      title: 'Location',
                      value: _country.isEmpty ? 'Not set' : '🌍 $_country',
                      icon: Icons.location_on_outlined,
                      onEdit: _editLocation,
                    ),

                    const SizedBox(height: 24),

                    // Weather Summary
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Weather Summary',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextButton(
                              onPressed: _editWeather,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Edit',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        WeatherCard(
                          location: _country.isEmpty
                              ? 'Location not set'
                              : _city != null && _city!.isNotEmpty
                                  ? '${_city!}, $_country'
                                  : _country,
                          temperature: _temperature,
                          condition: _condition,
                          feelsLike: _feelsLike,
                          weatherIcon: _weatherIcon,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                  Icons.check_circle_outline,
                                  color: theme.colorScheme.primary,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Weather-based meal recommendations enabled',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Completion message
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.secondary.withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.celebration,
                            color: theme.colorScheme.secondary,
                            size: 32,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'You\'re all set!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your personalized BIM experience is ready. We\'ll help you achieve your health goals with smart meal recommendations.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.secondary,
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
