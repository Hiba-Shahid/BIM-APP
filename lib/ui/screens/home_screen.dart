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
import '../../data/stores/diet_plan_store.dart';
import '../../data/models/daily_log_models.dart';
import '../../data/models/weather_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {

  int _selectedIndex = 0;
  
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  DailyLog? _todayLog;
  diet_plan_models.DietPlan? _activePlan;
  diet_plan_models.PlannedMeal? _mealOfTheDay;
  WeatherData? _weatherData;
  Map<String, dynamic>? _weeklyStats;
  String? _userId;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadData();
    DietPlanStore.activePlanNotifier.addListener(_onActivePlanChanged);

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  void _onItemTapped(int index) {

    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        break;
      case 1:
        context.push(AppRoutes.dietPlans);
        break;
      case 2:
        context.push(AppRoutes.foodCapture);
        break;
      case 3:
        context.push(AppRoutes.dailyLog);
        break;
      case 4:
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

  void _onActivePlanChanged() {

    if (!mounted) return;
    _loadData();
  }

  @override
  void didChangeDependencies() {

    super.didChangeDependencies();
    if (_hasLoadedOnce && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadData();
        }
      });
    }
  }

  @override
  void dispose() {
    DietPlanStore.activePlanNotifier.removeListener(_onActivePlanChanged);
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {

    setState(() => _isLoading = true);
    
    try {
      await DataManager.instance.ensureInitialized();
      
      _userId = await DataManager.instance.userStore.getCurrentUserId();
      if (_userId == null) {
        setState(() => _isLoading = false);
        return;
      }

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      final todayLogResult = await DataManager.instance.dailyLogsStore.getByDate(_userId!, todayDate);
      if (todayLogResult.isSuccess) {
        _todayLog = todayLogResult.data;
      }

      final activePlanResult = await DataManager.instance.dietPlanStore.getActivePlan(_userId!);
      if (activePlanResult.isSuccess && activePlanResult.data != null) {
        _activePlan = activePlanResult.data;
        _mealOfTheDay = _getMealOfTheDay(_activePlan!);
      }

      final weatherResult = await DataManager.instance.weatherStore.getCurrentWeatherData();
      if (weatherResult.isSuccess) {
        _weatherData = weatherResult.data;
      }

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
    
    final today = DateTime.now();
    final dayOfWeek = today.weekday;
    
    final day = plan.days.firstWhere(
      (d) => d.dayNumber == dayOfWeek,
      orElse: () => plan.days.first,
    );
    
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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.secondary,
            ],
          ).createShader(bounds),
          child: const Text(
            'BIM Dashboard',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                Icons.notifications_outlined,
                color: theme.colorScheme.primary,
              ),
              onPressed: () => _showPlaceholderSnackBar('Notifications'),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                Icons.settings_outlined,
                color: theme.colorScheme.primary,
              ),
              onPressed: () => _showPlaceholderSnackBar('Settings'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white,
                            theme.colorScheme.primary.withOpacity(0.02),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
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

                    if (_activePlan != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.green.shade50,
                                Colors.green.shade100,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.green.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                context.push('${AppRoutes.viewDietPlanMeals}/${_activePlan!.id}', extra: _activePlan);
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade600,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'ACTIVE',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _activePlan!.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (_activePlan!.description != null) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              _activePlan!.description!,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey.shade700,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                      color: Colors.green.shade700,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    Expanded(
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),

                            Consumer<UserProfileProvider>(
                              builder: (context, profileProvider, child) {
                                final name = profileProvider.profile?.name ?? 'User';
                                return Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary.withOpacity(0.08),
                                        theme.colorScheme.secondary.withOpacity(0.08),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              theme.colorScheme.primary,
                                              theme.colorScheme.secondary,
                                            ],
                                          ),
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: theme.colorScheme.primary.withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Good morning, $name!',
                                              style: theme.textTheme.titleLarge?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              'Ready to achieve your goals?',
                                              style: theme.textTheme.bodyMedium?.copyWith(
                                                color: theme.colorScheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 24),

                            CalorieProgressBar(
                              consumed: _todayLog?.nutritionSummary.totalCalories.toInt() ?? 0,
                              goal: _activePlan?.nutritionTargets.dailyCalories?.toInt() ?? 2000,
                              showAnimation: true,
                            ),

                            const SizedBox(height: 24),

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

                            CaptureFoodButton(
                              onTap: _onCaptureFood,
                              isFloating: false,
                            ),

                            const SizedBox(height: 24),

                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white,
                                    theme.colorScheme.primary.withOpacity(0.03),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              theme.colorScheme.primary,
                                              theme.colorScheme.secondary,
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.insights,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'This Week',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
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
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: theme.colorScheme.primary,
          unselectedItemColor: theme.colorScheme.onSurfaceVariant,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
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
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color,
                color.withOpacity(0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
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
