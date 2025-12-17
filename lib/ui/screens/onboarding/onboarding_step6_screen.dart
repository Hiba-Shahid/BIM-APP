import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../widgets/weather_card.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import '../../../services/weather_service.dart';

class OnboardingStep6Screen extends StatefulWidget {
  const OnboardingStep6Screen({super.key});

  @override
  State<OnboardingStep6Screen> createState() => _OnboardingStep6ScreenState();
}

class _OnboardingStep6ScreenState extends State<OnboardingStep6Screen> {
  bool _useWeatherForMeals = true;
  String? _city;
  String? _country;
  double? _lat;
  double? _lon;

  String _temperature = '--';
  String _condition = 'Fetching weather...';
  String _feelsLike = '--';
  IconData _weatherIcon = Icons.wb_cloudy;

  @override
  void initState() {
    super.initState();
    _loadPreviousData();
  }

  Future<void> _loadWeather() async {
    if (_lat == null || _lon == null) return;

    try {
      final weather = await WeatherService.fetchCurrentWeather(
        latitude: _lat!,
        longitude: _lon!,
      );

      setState(() {
        _temperature = '${weather['temperature']}°C';
        _feelsLike = '${weather['temperature']}°C';
        _condition = _mapWeatherCode(weather['weathercode']);
        _weatherIcon = _mapWeatherIcon(weather['weathercode']);
      });
    } catch (e) {
      debugPrint('Weather API error: $e');
      setState(() {
        _condition = 'Unable to fetch weather';
        _weatherIcon = Icons.error;
      });
    }
  }

  Future<void> _loadPreviousData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult =
          await DataManager.instance.onboardingStore.getProgress('user_1');

      if (!progressResult.isSuccess || progressResult.data == null) return;

      final progress = progressResult.data!;
      final step5 = progress.steps['step5'];

      if (step5?.data != null) {
        _city = step5!.data!['city'];
        _country = step5.data!['country'];
        _lat = step5.data!['latitude'];
        _lon = step5.data!['longitude'];
      }

      final step6 = progress.steps['step6'];
      if (step6?.data != null) {
        _useWeatherForMeals = step6!.data!['useWeatherForMeals'] ?? true;
      }

      if (_lat != null && _lon != null) {
        await _loadWeather();
      }

      setState(() {});
    } catch (e) {
      debugPrint('Weather load error: $e');
    }
  }

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {'useWeatherForMeals': _useWeatherForMeals};

        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step6',
          OnboardingStep(
            id: 'step6',
            title: 'Weather Preferences',
            description: 'Use weather for meal suggestions',
            type: OnboardingStepType.preferences,
            data: stepData,
            isCompleted: false,
          ),
        );
      });
    } catch (e) {
      debugPrint('Error saving onboarding data: $e');
    }
  }

  void _next() {
    _saveData();
    context.go(AppRoutes.onboardingSummary);
  }

  String _mapWeatherCode(int code) {
    // Simplified mapping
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Local weather'),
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    WeatherCard(
                      location: '${_city ?? 'Your city'}, ${_country ?? ''}',
                      temperature: _temperature,
                      condition: _condition,
                      feelsLike: _feelsLike,
                      weatherIcon: _weatherIcon,
                    ),
                    const SizedBox(height: 32),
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
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.restaurant_menu,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  'Use weather to tailor meals',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Switch(
                                value: _useWeatherForMeals,
                                onChanged: (value) {
                                  setState(() => _useWeatherForMeals = value);
                                },
                                activeThumbColor: theme.colorScheme.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Weather helps suggest seasonal foods and beverages that match your local climate conditions.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_useWeatherForMeals)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Smart meal suggestions',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '• Cooling foods in hot weather\n'
                              '• Warming meals in cold weather\n'
                              '• Seasonal ingredients and recipes\n'
                              '• Hydration recommendations',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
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
}
