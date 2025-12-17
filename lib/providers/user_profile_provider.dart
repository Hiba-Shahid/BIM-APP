import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_profile.dart';
import '../services/user_profile_service.dart';
import '../data/data_manager.dart';

enum ProfileLoadingState {
  initial,
  loading,
  loaded,
  error,
}

enum ProfileUpdateState {
  idle,
  updating,
  success,
  error,
}

class UserProfileProvider extends ChangeNotifier {
  final UserProfileService _profileService = UserProfileService();
  final ImagePicker _imagePicker = ImagePicker();

  // State
  UserProfile? _profile;
  ProfileLoadingState _loadingState = ProfileLoadingState.initial;
  ProfileUpdateState _updateState = ProfileUpdateState.idle;
  String? _errorMessage;
  File? _selectedImageFile;
  String? _imageUploadUrl;

  // Form state for editing
  bool _isEditing = false;
  Map<String, dynamic> _editingData = {};
  final Map<String, String?> _validationErrors = {};

  // Getters
  UserProfile? get profile => _profile;
  ProfileLoadingState get loadingState => _loadingState;
  ProfileUpdateState get updateState => _updateState;
  String? get errorMessage => _errorMessage;
  bool get isEditing => _isEditing;
  File? get selectedImageFile => _selectedImageFile;
  String? get imageUploadUrl => _imageUploadUrl;
  Map<String, dynamic> get editingData => _editingData;
  Map<String, String?> get validationErrors => _validationErrors;

  bool get hasProfile => _profile != null;
  bool get isLoading => _loadingState == ProfileLoadingState.loading;
  bool get isUpdating => _updateState == ProfileUpdateState.updating;

  /// Initialize and load user profile
  Future<void> initialize() async {
    if (_loadingState == ProfileLoadingState.loading) return;

    _setLoadingState(ProfileLoadingState.loading);
    _clearError();

    try {
      // First try to load from local storage
      final localProfile = await _profileService.getLocalProfile();

      if (localProfile != null) {
        _profile = localProfile;
        _setLoadingState(ProfileLoadingState.loaded);
        notifyListeners();
      }

      // Then try to fetch from server and update
      try {
        // Check if user has auth token before making server request
        final hasToken = await _profileService.getAuthToken();
        if (hasToken != null) {
          final serverProfile = await _profileService.fetchProfileFromServer();
          if (serverProfile != null) {
            _profile = serverProfile;
            notifyListeners();
          }
        } else {
          // No token found - this is expected for new users during onboarding
          // Skip server fetch and continue with local profile or create from onboarding data
        }
      } catch (e) {
        // Server fetch failed, but we have local data
        print('Server fetch failed, using local profile: $e');
      }

      // If no profile exists, try to load from onboarding data
      if (_profile == null) {
        try {
          await DataManager.instance.ensureInitialized();
          final progressResult = await DataManager.instance.onboardingStore.getProgress('user_1');
          
          if (progressResult.isSuccess && progressResult.data != null) {
            final progress = progressResult.data!;
            final step1 = progress.steps['step1'];
            final step2 = progress.steps['step2'];
            
            if (step1?.data != null) {
              final firstName = step1!.data!['firstName'] ?? 'User';
              final height = (step1.data!['height'] as num?)?.toDouble() ?? 175.0;
              final weight = (step1.data!['weight'] as num?)?.toDouble() ?? 75.0;
              final isMetric = step1.data!['isMetric'] ?? true;
              
              // Parse dateOfBirth from stored ISO string
              DateTime? dateOfBirth;
              final dobString = step1.data!['dateOfBirth'];
              if (dobString != null && dobString.isNotEmpty) {
                try {
                  dateOfBirth = DateTime.parse(dobString);
                } catch (e) {
                  dateOfBirth = null;
                }
              }
              
              // Create profile from onboarding data
              _profile = UserProfile(
                id: 'user_1',
                name: firstName,
                email: '',
                username: firstName.toLowerCase(),
                dateOfBirth: dateOfBirth,
                height: height,
                weight: weight,
                preferredHeightUnit: isMetric ? HeightUnit.cm : HeightUnit.ft,
                preferredWeightUnit: isMetric ? WeightUnit.kg : WeightUnit.lbs,
                dietType: step2?.data != null ? _parseDietType(step2!.data!['dietType']) : DietType.regular,
              );
              
              await _profileService.saveLocalProfile(_profile!);
              notifyListeners();
            }
          }
        } catch (e) {
          print('Error loading onboarding data: $e');
        }
        
        // If still no profile, create a mock one for development
        if (_profile == null) {
          _profile = _profileService.createMockProfile();
          await _profileService.saveLocalProfile(_profile!);
        }
      }

      _setLoadingState(ProfileLoadingState.loaded);
    } catch (e) {
      _setError('Failed to load profile: $e');
      _setLoadingState(ProfileLoadingState.error);
    }
  }

  /// Parse diet type string to DietType enum
  DietType _parseDietType(String? dietTypeStr) {
    if (dietTypeStr == null) return DietType.regular;
    
    switch (dietTypeStr.toLowerCase()) {
      case 'vegetarian':
        return DietType.vegetarian;
      default:
        return DietType.regular;
    }
  }

  /// Start editing profile
  void startEditing() {
    if (_profile == null) return;

    _isEditing = true;
    _editingData = {
      'name': _profile!.name,
      'email': _profile!.email,
      'username': _profile!.username,
      'dateOfBirth': _profile!.dateOfBirth,
      'height': _profile!.displayHeight,
      'weight': _profile!.displayWeight,
      'preferredHeightUnit': _profile!.preferredHeightUnit,
      'preferredWeightUnit': _profile!.preferredWeightUnit,
      'dietType': _profile!.dietType,
    };
    _validationErrors.clear();
    _selectedImageFile = null;
    _imageUploadUrl = null;
    notifyListeners();
  }

  /// Update editing field
  void updateEditingField(String field, dynamic value) {
    _editingData[field] = value;
    _validationErrors
        .remove(field); // Clear validation error when user starts typing
    notifyListeners();
  }

  /// Pick profile image
  Future<void> pickProfileImage({required ImageSource source}) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );

      if (image != null) {
        _selectedImageFile = File(image.path);
        notifyListeners();
      }
    } catch (e) {
      _setError('Failed to pick image: $e');
    }
  }

  /// Remove selected image
  void removeSelectedImage() {
    _selectedImageFile = null;
    _imageUploadUrl = null;
    notifyListeners();
  }

  /// Validate form data
  bool _validateForm() {
    _validationErrors.clear();

    // Name validation
    if (_editingData['name'] == null ||
        _editingData['name'].toString().trim().isEmpty) {
      _validationErrors['name'] = 'Name is required';
    }

    // Email validation
    final email = _editingData['email']?.toString().trim();
    if (email == null || email.isEmpty) {
      _validationErrors['email'] = 'Email is required';
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      _validationErrors['email'] = 'Invalid email format';
    }

    // Height validation
    final height = _editingData['height'];
    if (height == null || height <= 0) {
      _validationErrors['height'] = 'Valid height is required';
    }

    // Weight validation
    final weight = _editingData['weight'];
    if (weight == null || weight <= 0) {
      _validationErrors['weight'] = 'Valid weight is required';
    }

    return _validationErrors.isEmpty;
  }

  /// Save profile changes
  Future<void> saveProfile() async {
    if (!_isEditing || _profile == null) return;

    if (!_validateForm()) {
      notifyListeners();
      return;
    }

    _setUpdateState(ProfileUpdateState.updating);
    _clearError();

    try {
      String? profilePictureUrl = _profile!.profilePictureUrl;
      String? profilePicturePath = _profile!.profilePicturePath;

      // Upload new image if selected
      if (_selectedImageFile != null) {
        try {
          profilePictureUrl =
              await _profileService.uploadProfilePicture(_selectedImageFile!);
          profilePicturePath = _selectedImageFile!.path;
        } catch (e) {
          // If image upload fails, keep the old image
          print('Image upload failed: $e');
        }
      }

      // Convert height and weight to standard units (cm, kg)
      final heightUnit = _editingData['preferredHeightUnit'] as HeightUnit;
      final weightUnit = _editingData['preferredWeightUnit'] as WeightUnit;

      double heightInCm = _editingData['height'].toDouble();
      if (heightUnit == HeightUnit.ft) {
        heightInCm = heightInCm * 30.48; // Convert feet to cm
      }

      double weightInKg = _editingData['weight'].toDouble();
      if (weightUnit == WeightUnit.lbs) {
        weightInKg = weightInKg / 2.20462; // Convert lbs to kg
      }

      // Create updated profile
      final updatedProfile = _profile!.copyWith(
        name: _editingData['name'].toString().trim(),
        email: _editingData['email'].toString().trim(),
        username: _editingData['username']?.toString().trim(),
        dateOfBirth: _editingData['dateOfBirth'] as DateTime?,
        height: heightInCm,
        weight: weightInKg,
        preferredHeightUnit: heightUnit,
        preferredWeightUnit: weightUnit,
        dietType: _editingData['dietType'] as DietType,
        profilePictureUrl: profilePictureUrl,
        profilePicturePath: profilePicturePath,
        updatedAt: DateTime.now(),
      );

      // Save to server and local storage
      try {
        _profile = await _profileService.updateProfileOnServer(updatedProfile);
      } catch (e) {
        // If server update fails, save locally
        print('Server update failed, saving locally: $e');
        await _profileService.saveLocalProfile(updatedProfile);
        _profile = updatedProfile;
      }

      _setUpdateState(ProfileUpdateState.success);
      _cancelEditing();

      // Reset success state after a short delay
      Future.delayed(const Duration(seconds: 2), () {
        if (_updateState == ProfileUpdateState.success) {
          _setUpdateState(ProfileUpdateState.idle);
        }
      });
    } catch (e) {
      _setError('Failed to save profile: $e');
      _setUpdateState(ProfileUpdateState.error);
    }
  }

  /// Cancel editing
  void cancelEditing() {
    _cancelEditing();
    notifyListeners();
  }

  void _cancelEditing() {
    _isEditing = false;
    _editingData.clear();
    _validationErrors.clear();
    _selectedImageFile = null;
    _imageUploadUrl = null;
  }

  /// Update notification settings
  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    if (_profile == null) return;

    _setUpdateState(ProfileUpdateState.updating);
    _clearError();

    try {
      final updatedSettings =
          await _profileService.updateNotificationSettings(settings);
      _profile = _profile!.copyWith(notificationSettings: updatedSettings);
      _setUpdateState(ProfileUpdateState.success);

      // Reset success state after a short delay
      Future.delayed(const Duration(seconds: 2), () {
        if (_updateState == ProfileUpdateState.success) {
          _setUpdateState(ProfileUpdateState.idle);
        }
      });
    } catch (e) {
      _setError('Failed to update notification settings: $e');
      _setUpdateState(ProfileUpdateState.error);
    }
  }

  /// Logout user
  Future<void> logout() async {
    _setLoadingState(ProfileLoadingState.loading);
    _clearError();

    try {
      await _profileService.logoutFromServer();

      // Clear all local data including onboarding data
      _profile = null;
      _cancelEditing();
      
      // Clear onboarding data from DataManager
      try {
        await DataManager.instance.ensureInitialized();
        await DataManager.instance.onboardingStore.clearAll();
      } catch (e) {
        print('Error clearing onboarding data: $e');
      }
      
      _setLoadingState(ProfileLoadingState.initial);
      _setUpdateState(ProfileUpdateState.idle);
    } catch (e) {
      _setError('Logout failed: $e');
      _setLoadingState(ProfileLoadingState.error);
    }
  }

  /// Refresh profile from server
  Future<void> refreshProfile() async {
    if (_loadingState == ProfileLoadingState.loading) return;

    _setLoadingState(ProfileLoadingState.loading);
    _clearError();

    try {
      final serverProfile = await _profileService.fetchProfileFromServer();
      if (serverProfile != null) {
        _profile = serverProfile;
      }
      _setLoadingState(ProfileLoadingState.loaded);
    } catch (e) {
      _setError('Failed to refresh profile: $e');
      _setLoadingState(ProfileLoadingState.error);
    }
  }

  // Helper methods
  void _setLoadingState(ProfileLoadingState state) {
    _loadingState = state;
    notifyListeners();
  }

  void _setUpdateState(ProfileUpdateState state) {
    _updateState = state;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  /// Clear error message
  void clearError() {
    _clearError();
    notifyListeners();
  }
}
