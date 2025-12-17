import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../ui/screens/register_screen.dart';
import '../ui/screens/login_screen.dart';
import '../ui/screens/onboarding/onboarding_step1_screen.dart';
import '../ui/screens/onboarding/onboarding_step2_screen.dart';
import '../ui/screens/onboarding/onboarding_step3_screen.dart';
import '../ui/screens/onboarding/onboarding_step4_screen.dart';
import '../ui/screens/onboarding/onboarding_step5_screen.dart';
import '../ui/screens/onboarding/onboarding_step6_screen.dart';
import '../ui/screens/onboarding/onboarding_medical_screen.dart';
import '../ui/screens/onboarding/onboarding_summary_screen.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/food_capture_screen.dart';
import '../ui/screens/daily_log_screen.dart';
import '../ui/screens/profile_screen.dart';
import '../ui/screens/edit_profile_screen.dart';
import '../ui/screens/notification_settings_screen.dart';
import '../ui/screens/intro_screen.dart';
import '../ui/screens/diet_plan_screen.dart';
import '../ui/screens/create_diet_plan_screen.dart';
import '../ui/screens/ai_diet_plan_screen.dart';
import '../ui/screens/welcome_screen.dart';

// ADD THESE IMPORTED SCREENS
import '../ui/screens/edit_diet_plan_screen.dart'; // Create this file if it doesn't exist
import '../ui/screens/view_diet_plan_screen.dart'; // Optional: for view-only
import '../ui/screens/ai_diet_plan_meal_detail_screen.dart'; // Make sure this file exists and contains AIDietPlanMealDetailScreen

// Import the DietPlan model
import '../../data/models/diet_plan_models.dart';

import '../utils/preferences_helper.dart';
import 'app_routes.dart';

class AppRouter {
  static final GoRouter _router = GoRouter(
    initialLocation: AppRoutes.welcome,
    redirect: (context, state) async {
      if (state.fullPath == AppRoutes.welcome) {
        final isFirstTime = await PreferencesHelper.isFirstTimeUser();
        if (!isFirstTime && state.fullPath == AppRoutes.welcome) {
          return AppRoutes.home;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.intro,
        name: 'intro',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const IntroScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep1,
        name: 'onboarding-step1',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep1Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep2,
        name: 'onboarding-step2',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep2Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep3,
        name: 'onboarding-step3',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep3Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep4,
        name: 'onboarding-step4',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep4Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep5,
        name: 'onboarding-step5',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep5Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingMedical,
        name: 'onboarding-medical',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingMedicalScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingStep6,
        name: 'onboarding-step6',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingStep6Screen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingSummary,
        name: 'onboarding-summary',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const OnboardingSummaryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.foodCapture,
        name: 'food-capture',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const FoodCaptureScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dailyLog,
        name: 'daily-log',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const DailyLogScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const ProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        name: 'edit-profile',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        name: 'notification-settings',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const NotificationSettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dietPlans,
        name: 'diet-plans',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const DietPlanScreen(),
        ),
        routes: [
          // Nested routes for diet plans
          GoRoute(
            path: 'create', // This becomes /diet-plans/create
            name: 'create-diet-plan',
            pageBuilder: (context, state) => _buildPageWithTransition(
              context: context,
              state: state,
              child: const CreateDietPlanScreen(),
            ),
          ),
          GoRoute(
            path: 'edit/:id/:planId', // This becomes /diet-plans/edit/:id/:planId
            name: 'edit-diet-plan',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              final planId = state.pathParameters['planId']!;
              return _buildPageWithTransition(
                context: context,
                state: state,
                child: EditDietPlanScreen(id: id, planId: planId),
              );
            },
          ),
          GoRoute(
            path: 'view/:id', // This becomes /diet-plans/view/:id
            name: 'view-diet-plan',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _buildPageWithTransition(
                context: context,
                state: state,
                child: ViewDietPlanScreen(planId: id), // Create this if needed
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.createDietPlan, // Keep this for backward compatibility
        name: 'create-diet-plan-alt',
        pageBuilder: (context, state) => _buildPageWithTransition(
          context: context,
          state: state,
          child: const CreateDietPlanScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.aiDietPlan,
        name: 'ai-diet-plan',
        pageBuilder: (context, state) {
          final extras = state.extra as Map<String, dynamic>?;
          if (extras == null) {
            return _buildPageWithTransition(
              context: context,
              state: state,
              child: const Scaffold(
                body: Center(
                  child: Text('No data provided'),
                ),
              ),
            );
          }
          return _buildPageWithTransition(
            context: context,
            state: state,
            child: AIDietPlanScreen(
              profile: extras['profile'],
              healthGoal: extras['healthGoal'] ?? 'Healthy Living',
              targetWeight: extras['targetWeight'],
              activityLevel: extras['activityLevel'] ?? 'Moderate',
              country: extras['country'] ?? '',
              province: extras['province'],
              city: extras['city'],
              region: extras['region'],
              medicalConditions: extras['medicalConditions'] ?? [],
              allergies: extras['allergies'],
              pastMedicalConditions: extras['pastMedicalConditions'],
            ),
          );
        },
      ),
      // ADD THIS ROUTE FOR AI DIET PLAN MEAL DETAIL
      GoRoute(
        path: '/ai-diet-plan/meal-detail/:id',
        name: 'ai-diet-plan-meal-detail',
        pageBuilder: (context, state) {
          final plan = state.extra as DietPlan?; // Pass the DietPlan as extra
          final id = state.pathParameters['id']!;
          // Replace with your actual detail screen
          return _buildPageWithTransition(
            context: context,
            state: state,
            child: AiDietPlanMealDetailScreen(plan: plan!, planId: id),
          );
        },
      ),
      // ADD ROUTE FOR VIEW DIET PLAN MEALS (from three dots menu)
      GoRoute(
        path: '/diet-plan/meals/:id',
        name: 'view-diet-plan-meals',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final plan = state.extra as DietPlan?;
          
          if (plan != null) {
            return _buildPageWithTransition(
              context: context,
              state: state,
              child: AiDietPlanMealDetailScreen(plan: plan, planId: id),
            );
          } else {
            // If plan not provided, show error
            return _buildPageWithTransition(
              context: context,
              state: state,
              child: Scaffold(
                appBar: AppBar(title: const Text('Error')),
                body: const Center(
                  child: Text('Diet plan not found'),
                ),
              ),
            );
          }
        },
      ),
    ],
  );

  static GoRouter get router => _router;

  static Page<dynamic> _buildPageWithTransition({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (kIsWeb) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        }

        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;

        var tween = Tween(begin: begin, end: end).chain(
          CurveTween(curve: curve),
        );

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}
