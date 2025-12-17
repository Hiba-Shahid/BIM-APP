class AppRoutes {
  static const String welcome = '/welcome';
  static const String intro = '/intro';
  static const String register = '/register';
  static const String login = '/login';
  static const String onboardingStep1 = '/onboarding/1';
  static const String onboardingStep2 = '/onboarding/2';
  static const String onboardingStep3 = '/onboarding/3';
  static const String onboardingStep4 = '/onboarding/4';
  static const String onboardingStep5 = '/onboarding/5';
  static const String onboardingStep6 = '/onboarding/6';
  static const String onboardingMedical = '/onboarding/medical';
  static const String onboardingSummary = '/onboarding/summary';
  static const String home = '/home';
  static const String foodCapture = '/food-capture';
  static const String dailyLog = '/daily-log';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String notificationSettings = '/profile/notifications';
  static const String dietPlans = '/diet-plans';
  static const String aiDietPlan = '/ai-diet-plan';
  static const String createDietPlan = '/diet-plans/create';
  
  // Add parameter routes
  static const String editDietPlan = '/diet-plans/edit/:id';
  static const String viewDietPlan = '/diet-plans/view/:id';
  static const String viewDietPlanMeals = '/diet-plan/meals';
  
  static const String viewMeal = '/meal/view/:id';
  static const String createMeal = '/meal/create';
  static const String editMeal = '/meal/edit/:id';
  static const String aiDietPlanMealDetail = '/ai-diet-plan/meal-detail';
}