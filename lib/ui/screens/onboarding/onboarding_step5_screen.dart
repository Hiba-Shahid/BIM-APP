import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/progress_indicator.dart' as custom;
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4E5DE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF6B9F8F).withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFF2C5446)),
                      onPressed: () => context.go(AppRoutes.onboardingStep4),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'Where are you located?',
                      style: TextStyle(
                        color: Color(0xFF2C5446),
                        fontSize: 24,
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
                currentStep: 5,
                totalSteps: 6,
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
                          gradient: _isLocationDetected
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF6B9F8F),
                                    Color(0xFF4A7C6D),
                                  ],
                                )
                              : null,
                          color: _isLocationDetected
                              ? null
                              : const Color(0xFFD4E5DE),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _isLocationDetected
                                ? const Color(0xFF6B9F8F)
                                : const Color(0xFFD4E5DE),
                            width: _isLocationDetected ? 2 : 1,
                          ),
                          boxShadow: _isLocationDetected
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF6B9F8F).withOpacity(0.3),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: _isLocationDetected
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFF6B9F8F),
                                          Color(0xFF4A7C6D),
                                        ],
                                      )
                                    : null,
                                color: _isLocationDetected
                                    ? null
                                    : const Color(0xFFD4E5DE).withOpacity(0.6),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.my_location,
                                color: _isLocationDetected ? Colors.white : const Color(0xFF2C5446),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Detect automatically',
                                    style: TextStyle(
                                      color: Color(0xFF2C5446),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _isDetectingLocation
                                      ? Row(
                                          children: [
                                            const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF6B9F8F),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Detecting location...',
                                              style: TextStyle(
                                                color: const Color(0xFF2C5446).withOpacity(0.7),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Text(
                                          _isLocationDetected
                                              ? '${_cityController.text.isNotEmpty ? '${_cityController.text}, ' : ''}${_searchController.text}'
                                              : 'Use GPS to find your location',
                                          style: TextStyle(
                                            color: const Color(0xFF2C5446).withOpacity(0.6),
                                            fontSize: 13,
                                          ),
                                        ),
                                ],
                              ),
                            ),
                            if (_isLocationDetected)
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF6B9F8F),
                                size: 28,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: Divider(
                            color: const Color(0xFF6B9F8F).withOpacity(0.2),
                            thickness: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'or',
                            style: TextStyle(
                              color: const Color(0xFF2C5446).withOpacity(0.5),
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Divider(
                            color: const Color(0xFF6B9F8F).withOpacity(0.2),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'Country',
                      style: TextStyle(
                        color: const Color(0xFF2C5446).withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5DE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6B9F8F).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Color(0xFF2C5446)),
                        decoration: InputDecoration(
                          hintText: 'Enter your country',
                          hintStyle: TextStyle(
                            color: const Color(0xFF2C5446).withOpacity(0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          prefixIcon: Icon(
                            Icons.flag,
                            color: const Color(0xFF2C5446).withOpacity(0.6),
                          ),
                        ),
                      ),
                    ),
                    if (hasSearchedCountry && _filteredCountries.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        constraints: const BoxConstraints(maxHeight: 250),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4E5DE),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF6B9F8F).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _filteredCountries.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            color: const Color(0xFF6B9F8F).withOpacity(0.1),
                          ),
                          itemBuilder: (context, index) {
                            final country = _filteredCountries[index];
                            final isSelected =
                                _searchController.text.trim() == country;

                            return ListTile(
                              title: Text(
                                country,
                                style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFF6B9F8F)
                                      : const Color(0xFF2C5446),
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF6B9F8F),
                                      size: 22,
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
                    Text(
                      'Province',
                      style: TextStyle(
                        color: const Color(0xFF2C5446).withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5DE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6B9F8F).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _provinceController,
                        style: const TextStyle(color: Color(0xFF2C5446)),
                        decoration: InputDecoration(
                          hintText: 'e.g. Sindh (optional)',
                          hintStyle: TextStyle(
                            color: const Color(0xFF2C5446).withOpacity(0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'City',
                      style: TextStyle(
                        color: const Color(0xFF2C5446).withOpacity(0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5DE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6B9F8F).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _cityController,
                        style: const TextStyle(color: Color(0xFF2C5446)),
                        decoration: InputDecoration(
                          hintText: 'e.g. Karachi (optional)',
                          hintStyle: TextStyle(
                            color: const Color(0xFF2C5446).withOpacity(0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                      ),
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
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E5DE),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6B9F8F).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: TextButton(
                        onPressed: () => context.go(AppRoutes.onboardingStep4),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Back',
                          style: TextStyle(
                            color: Color(0xFF2C5446),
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
                        gradient: _canProceed
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFF6B9F8F),
                                  Color(0xFF4A7C6D),
                                ],
                              )
                            : null,
                        color: _canProceed
                            ? null
                            : const Color(0xFFD4E5DE),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: _canProceed
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF6B9F8F).withOpacity(0.4),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ]
                            : null,
                      ),
                      child: TextButton(
                        onPressed: _canProceed ? _next : null,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Next',
                          style: TextStyle(
                            color: _canProceed ? Colors.white : const Color(0xFF2C5446),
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
