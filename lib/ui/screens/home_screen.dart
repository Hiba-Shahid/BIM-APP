import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../widgets/calorie_progress_bar.dart';
import '../widgets/weather_card.dart';
import '../widgets/meal_of_the_day_card.dart';
import '../widgets/capture_food_button.dart';
import '../../router/app_routes.dart';
import '../../providers/user_profile_provider.dart';
import '../../data/data_manager.dart';
import '../../data/models/diet_plan_models.dart' as diet_plan_models;
import '../../data/models/daily_log_models.dart';
import '../../data/models/weather_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  // Dynamic data state
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  DailyLog? _todayLog;
  diet_plan_models.DietPlan? _activePlan;
  diet_plan_models.PlannedMeal? _mealOfTheDay;
  WeatherData? _weatherData;
  Map<String, dynamic>? _weeklyStats;
  String? _userId;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on selected tab
    switch (index) {
      case 0: // Home - already here
        break;
      case 1: // Diet
        context.push(AppRoutes.dietPlans);
        break;
      case 2: // Capture
        context.push(AppRoutes.foodCapture);
        break;
      case 3: // Library
        context.push(AppRoutes.dailyLog);
        break;
      case 4: // Profile
        context.push(AppRoutes.profile);
        break;
    }
  }

  void _showPlaceholderSnackBar(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature screen coming soon!'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onViewMeal() {
    _showPlaceholderSnackBar('Meal details');
  }

  void _onCaptureFood() {
    context.push(AppRoutes.foodCapture);
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload data when screen becomes visible again (e.g., returning from diet plans screen)
    // Only reload if we've loaded once before to avoid excessive reloads
    if (_hasLoadedOnce && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadData();
        }
      });
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      await DataManager.instance.ensureInitialized();
      
      // Get current user ID
      _userId = await DataManager.instance.userStore.getCurrentUserId();
      if (_userId == null) {
        setState(() => _isLoading = false);
        return;
      }

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Load today's log
      final todayLogResult = await DataManager.instance.dailyLogsStore.getByDate(_userId!, todayDate);
      if (todayLogResult.isSuccess) {
        _todayLog = todayLogResult.data;
      }

      // Load active diet plan
      final activePlanResult = await DataManager.instance.dietPlanStore.getActivePlan(_userId!);
      if (activePlanResult.isSuccess && activePlanResult.data != null) {
        _activePlan = activePlanResult.data;
        _mealOfTheDay = _getMealOfTheDay(_activePlan!);
      }

      // Load weather data
      final weatherResult = await DataManager.instance.weatherStore.getCurrentWeatherData();
      if (weatherResult.isSuccess) {
        _weatherData = weatherResult.data;
      }

      // Load weekly stats
      final weekStart = todayDate.subtract(Duration(days: todayDate.weekday - 1));
      final weeklyResult = await DataManager.instance.dailyLogsStore.getWeeklySummary(_userId!, weekStart);
      if (weeklyResult.isSuccess) {
        _weeklyStats = weeklyResult.data;
      }
    } catch (e) {
      print('Error loading home screen data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasLoadedOnce = true;
        });
      }
    }
  }

  diet_plan_models.PlannedMeal? _getMealOfTheDay(diet_plan_models.DietPlan plan) {
    if (plan.days.isEmpty) return null;
    
    // Get today's day number (1-7 for weekly plans)
    final today = DateTime.now();
    final dayOfWeek = today.weekday; // 1 = Monday, 7 = Sunday
    
    // Find the day in the plan
    final day = plan.days.firstWhere(
      (d) => d.dayNumber == dayOfWeek,
      orElse: () => plan.days.first,
    );
    
    // Get lunch meal (or first meal if no lunch)
    final lunchMeal = day.meals.firstWhere(
      (m) => m.mealType == diet_plan_models.MealType.lunch,
      orElse: () => day.meals.isNotEmpty ? day.meals.first : throw StateError('No meals'),
    );
    
    return lunchMeal;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('BIM Dashboard'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _showPlaceholderSnackBar('Notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _showPlaceholderSnackBar('Settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Fixed Meal of the Day section at top
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    child: _mealOfTheDay != null
                        ? MealOfTheDayCard(
                            mealName: _mealOfTheDay!.name,
                            description: _mealOfTheDay!.instructions ?? 'Delicious meal from your diet plan',
                            calories: _mealOfTheDay!.totalNutrition.calories.toInt(),
                            protein: _mealOfTheDay!.totalNutrition.protein.toStringAsFixed(0),
                            carbs: _mealOfTheDay!.totalNutrition.carbs.toStringAsFixed(0),
                            fat: _mealOfTheDay!.totalNutrition.fat.toStringAsFixed(0),
                            onViewMeal: _onViewMeal,
                          )
                        : MealOfTheDayCard(
                            mealName: 'No Active Plan',
                            description: 'Create or activate a diet plan to see your meal of the day',
                            calories: 0,
                            protein: '0',
                            carbs: '0',
                            fat: '0',
                            onViewMeal: () {
                              context.push(AppRoutes.dietPlans);
                            },
                          ),
                  ),

            // Other content in fixed column
            Expanded(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Welcome Section
                    Consumer<UserProfileProvider>(
                      builder: (context, profileProvider, child) {
                        final name = profileProvider.profile?.name ?? 'User';
                        return Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.person,
                                color: theme.colorScheme.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Good morning, $name!',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Ready to achieve your health goals?',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 24),

                    // Daily Calorie Progress
                    CalorieProgressBar(
                      consumed: _todayLog?.nutritionSummary.totalCalories.toInt() ?? 0,
                      goal: _activePlan?.nutritionTargets.dailyCalories?.toInt() ?? 2000,
                      showAnimation: true,
                    ),

                    const SizedBox(height: 24),

                    // Weather Widget
                    _weatherData != null
                        ? WeatherCard(
                            location: _weatherData!.locationName,
                            temperature: '${_weatherData!.current.temperature.toStringAsFixed(0)}°C',
                            condition: _weatherData!.current.description,
                            feelsLike: '${_weatherData!.current.feelsLike.toStringAsFixed(0)}°C',
                            weatherIcon: _getWeatherIcon(_weatherData!.current.condition.name),
                          )
                        : const WeatherCard(
                            location: 'Location',
                            temperature: '--°C',
                            condition: 'Unknown',
                            feelsLike: '--°C',
                            weatherIcon: Icons.wb_cloudy,
                          ),

                    const SizedBox(height: 24),

                    // Capture Food Button
                    CaptureFoodButton(
                      onTap: _onCaptureFood,
                      isFloating: false,
                    ),

                    const SizedBox(height: 24),

                    // Quick Stats Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'This Week',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildQuickStat(
                                context,
                                'Meals Logged',
                                '${_todayLog?.foodEntries.length ?? 0}',
                                Icons.restaurant_menu,
                                theme.colorScheme.primary,
                              ),
                              _buildQuickStat(
                                context,
                                'Avg Calories',
                                _weeklyStats != null
                                    ? (_weeklyStats!['averageCalories'] as double).toStringAsFixed(0)
                                    : '0',
                                Icons.local_fire_department,
                                theme.colorScheme.secondary,
                              ),
                              _buildQuickStat(
                                context,
                                'Water Intake',
                                _todayLog != null && _todayLog!.nutritionSummary.totalWater > 0
                                    ? '${(_todayLog!.nutritionSummary.totalWater / 1000).toStringAsFixed(1)}L'
                                    : '0L',
                                Icons.water_drop,
                                Colors.blue,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: theme.colorScheme.onSurfaceVariant,
        backgroundColor: theme.colorScheme.surface,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_outlined),
            activeIcon: Icon(Icons.restaurant),
            label: 'Diet',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt_outlined),
            activeIcon: Icon(Icons.camera_alt),
            label: 'Capture',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books_outlined),
            activeIcon: Icon(Icons.library_books),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  IconData _getWeatherIcon(String condition) {
    final lowerCondition = condition.toLowerCase();
    if (lowerCondition.contains('sun') || lowerCondition.contains('clear')) {
      return Icons.wb_sunny;
    } else if (lowerCondition.contains('cloud')) {
      return Icons.wb_cloudy;
    } else if (lowerCondition.contains('rain')) {
      return Icons.grain;
    } else if (lowerCondition.contains('storm') || lowerCondition.contains('thunder')) {
      return Icons.flash_on;
    } else if (lowerCondition.contains('snow')) {
      return Icons.ac_unit;
    } else if (lowerCondition.contains('fog') || lowerCondition.contains('mist')) {
      return Icons.blur_on;
    }
    return Icons.wb_cloudy;
  }
}
