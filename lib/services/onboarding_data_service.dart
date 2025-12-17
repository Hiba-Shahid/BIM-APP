import '../models/user_profile.dart';
import '../data/data_manager.dart';
import '../data/models/onboarding_models.dart';

/// Service to populate onboarding store with existing user profile data
class OnboardingDataService {
  static final OnboardingDataService _instance = OnboardingDataService._internal();

  factory OnboardingDataService() {
    return _instance;
  }

  OnboardingDataService._internal();

  /// Populates onboarding store with user profile data for re-login scenarios
  /// This ensures onboarding screens display the user's existing data instead of empty fields
  Future<void> populateOnboardingFromProfile(UserProfile profile) async {
    try {
      await DataManager.instance.ensureInitialized();

      // Step 1: Personal Info (Name, DOB, Height, Weight, Unit)
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step1',
        OnboardingStep(
          id: 'step1',
          title: 'Personal Information',
          description: 'Tell us about yourself',
          type: OnboardingStepType.personalInfo,
          data: {
            'firstName': profile.name,
            'dateOfBirth': profile.dateOfBirth?.toIso8601String() ?? '',
            'height': profile.height,
            'weight': profile.weight,
            'isMetric': profile.preferredHeightUnit == HeightUnit.cm,
          },
          isCompleted: true,
        ),
      );

      // Step 2: Health Goals (defaults since profile doesn't store these)
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step2',
        const OnboardingStep(
          id: 'step2',
          title: 'Health Goals',
          description: 'What are your health goals?',
          type: OnboardingStepType.goals,
          data: {
            'goal': 'healthyLiving',
            'targetWeight': null,
          },
          isCompleted: false,
        ),
      );

      // Step 3: Activity Level (defaults)
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step3',
        const OnboardingStep(
          id: 'step3',
          title: 'Activity Level',
          description: 'How active are you?',
          type: OnboardingStepType.preferences,
          data: {
            'activityHours': 7.0,
          },
          isCompleted: false,
        ),
      );

      // Step 4: Diet Type
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step4',
        OnboardingStep(
          id: 'step4',
          title: 'Diet Preference',
          description: 'What is your diet preference?',
          type: OnboardingStepType.preferences,
          data: {
            'dietType': profile.dietType.toString().split('.').last,
          },
          isCompleted: true,
        ),
      );

      // Step 5: Location (empty - not stored in profile)
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step5',
        const OnboardingStep(
          id: 'step5',
          title: 'Location',
          description: 'Select your location',
          type: OnboardingStepType.preferences,
          data: {
            'country': null,
            'province': null,
            'city': null,
            'region': null,
          },
          isCompleted: false,
        ),
      );

      // Medical: empty - not stored in profile
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step_medical',
        const OnboardingStep(
          id: 'step_medical',
          title: 'Medical Background',
          description: 'Tell us about your medical background',
          type: OnboardingStepType.healthMetrics,
          data: {
            'conditions': [],
            'past_medical_conditions': null,
            'allergies': null,
          },
          isCompleted: false,
        ),
      );

      // Step 6: Final confirmation (empty)
      DataManager.instance.onboardingStore.updateStep(
        'user_1',
        'step6',
        const OnboardingStep(
          id: 'step6',
          title: 'Confirmation',
          description: 'Confirm your information',
          type: OnboardingStepType.completion,
          data: {
            'confirmed': false,
          },
          isCompleted: false,
        ),
      );

      print('✓ Onboarding data populated from user profile');
    } catch (e) {
      print('Error populating onboarding data: $e');
    }
  }
}
