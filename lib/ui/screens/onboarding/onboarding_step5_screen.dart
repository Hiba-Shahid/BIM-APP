import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_indicator.dart' as custom;
import '../../widgets/labeled_text_field.dart';
import '../../../router/app_routes.dart';
import '../../../data/data_manager.dart';
import '../../../data/models/onboarding_models.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class OnboardingStep5Screen extends StatefulWidget {
  const OnboardingStep5Screen({super.key});

  @override
  State<OnboardingStep5Screen> createState() => _OnboardingStep5ScreenState();
}

class _OnboardingStep5ScreenState extends State<OnboardingStep5Screen> {
  final _searchController = TextEditingController();
  final _provinceController = TextEditingController();
  final _cityController = TextEditingController();

  bool _isLocationDetected = false;
  bool _isDetectingLocation = false;
  String? _selectedCountry;

  double? _latitude;
  double? _longitude;

  final List<String> _countries = [
    'Afghanistan','Albania','Algeria','Argentina','Australia','Austria','Bangladesh',
    'Belgium','Brazil','Canada','China','Denmark','Egypt','Finland','France','Germany',
    'Greece','India','Indonesia','Iran','Iraq','Ireland','Italy','Japan','Jordan',
    'Kazakhstan','Kenya','Kuwait','Malaysia','Mexico','Netherlands','New Zealand',
    'Norway','Pakistan','Philippines','Poland','Portugal','Qatar','Russia','Saudi Arabia',
    'Singapore','South Africa','South Korea','Spain','Sri Lanka','Sweden','Switzerland',
    'Thailand','Turkey','UAE','United Kingdom','United States','Vietnam'
  ];

  List<String> _filteredCountries = [];
  bool hasSearchedCountry = false;

  @override
  void initState() {
    super.initState();
    _loadPreviousData();

    // Search listener for country
    _searchController.addListener(() {
      final query = _searchController.text.trim().toLowerCase();
      setState(() {
        hasSearchedCountry = query.isNotEmpty;
        _filteredCountries =
            _countries.where((c) => c.toLowerCase().contains(query)).toList();
      });
    });
  }

  Future<void> _loadPreviousData() async {
    try {
      await DataManager.instance.ensureInitialized();
      final progressResult =
          await DataManager.instance.onboardingStore.getProgress('user_1');

      if (progressResult.isSuccess && progressResult.data != null) {
        final progress = progressResult.data!;
        final step5Data = progress.steps['step5'];

        if (step5Data != null && step5Data.data != null) {
          setState(() {
            _selectedCountry = step5Data.data!['country'];
            _provinceController.text = step5Data.data!['province'] ?? '';
            _cityController.text = step5Data.data!['city'] ?? '';
            _latitude = step5Data.data!['latitude'];
            _longitude = step5Data.data!['longitude'];

            if (_selectedCountry != null) {
              _searchController.text = _selectedCountry!;
            }

            _isLocationDetected =
                step5Data.data!['locationDetected'] ?? false;
          });
        }
      }
    } catch (e) {
      print('Error loading onboarding data: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _detectLocation() async {
    setState(() => _isDetectingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enable location services')),
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Location permission permanently denied')),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      final place = placemarks.first;

      setState(() {
        _isLocationDetected = true;
        _searchController.text = place.country ?? '';
        _provinceController.text = place.administrativeArea ?? '';
        _cityController.text = place.locality ?? '';
        _latitude = position.latitude;
        _longitude = position.longitude;
        hasSearchedCountry = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to detect location')),
      );
      print('Error detecting location: $e');
    } finally {
      setState(() => _isDetectingLocation = false);
    }
  }

  bool get _canProceed =>
      _isLocationDetected || _searchController.text.trim().isNotEmpty;

  void _saveData() {
    try {
      DataManager.instance.ensureInitialized().then((_) {
        final stepData = {
          'country': _searchController.text.trim(),
          'locationDetected': _isLocationDetected,
          'province': _provinceController.text.trim().isEmpty
              ? null
              : _provinceController.text.trim(),
          'city': _cityController.text.trim().isEmpty
              ? null
              : _cityController.text.trim(),
          'latitude': _latitude,
          'longitude': _longitude,
        };

        DataManager.instance.onboardingStore.updateStep(
          'user_1',
          'step5',
          OnboardingStep(
            id: 'step5',
            title: 'Location',
            description: 'Select your location',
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
    if (_canProceed) {
      _saveData();
      context.go(AppRoutes.onboardingMedical);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Where are you located?'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.onboardingStep4),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(24),
              child: custom.ProgressIndicator(
                currentStep: 5,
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
                    GestureDetector(
                      onTap: _isDetectingLocation ? null : _detectLocation,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _isLocationDetected
                              ? theme.colorScheme.primary.withOpacity(0.1)
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _isLocationDetected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline.withOpacity(0.3),
                            width: _isLocationDetected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _isLocationDetected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.my_location,
                                color: _isLocationDetected
                                    ? Colors.white
                                    : theme.colorScheme.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Detect automatically',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: _isLocationDetected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  _isDetectingLocation
                                      ? Row(
                                          children: [
                                            SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: theme.colorScheme.primary,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text('Detecting location...',
                                                style: theme.textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: theme.colorScheme.primary,
                                                )),
                                          ],
                                        )
                                      : Text(
                                          _isLocationDetected
                                              ? '${_cityController.text.isNotEmpty ? '${_cityController.text}, ' : ''}${_searchController.text}'
                                              : 'Use GPS to find your location',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: _isLocationDetected
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                ],
                              ),
                            ),
                            if (_isLocationDetected)
                              Icon(
                                Icons.check_circle,
                                color: theme.colorScheme.primary,
                                size: 24,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(child: Divider(color: theme.dividerColor)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'or',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: theme.dividerColor)),
                      ],
                    ),
                    const SizedBox(height: 32),
                    // COUNTRY TEXTFIELD
                    LabeledTextField(
                      label: 'Country',
                      hintText: 'Enter your country',
                      leadingIcon: Icons.flag,
                      controller: _searchController,
                    ),
                    // COUNTRY LIST
                    if (hasSearchedCountry && _filteredCountries.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        constraints: const BoxConstraints(maxHeight: 250),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _filteredCountries.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            color: theme.dividerColor.withOpacity(0.4),
                          ),
                          itemBuilder: (context, index) {
                            final country = _filteredCountries[index];
                            final isSelected =
                                _searchController.text.trim() == country;

                            return ListTile(
                              title: Text(
                                country,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurface,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(
                                      Icons.check_circle,
                                      color: theme.colorScheme.primary,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  _searchController.text = country;
                                  _selectedCountry = country;
                                  hasSearchedCountry = false;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 16),
                    LabeledTextField(
                      label: 'Province',
                      hintText: 'e.g. Sindh (optional)',
                      controller: _provinceController,
                    ),
                    const SizedBox(height: 12),
                    LabeledTextField(
                      label: 'City',
                      hintText: 'e.g. Karachi (optional)',
                      controller: _cityController,
                    ),
                    const SizedBox(height: 24),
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
                      onPressed: () => context.go(AppRoutes.onboardingStep4),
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
