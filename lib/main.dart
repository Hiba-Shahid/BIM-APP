import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'config/supabase_config.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'providers/food_capture_provider.dart';
import 'providers/calorie_log_provider.dart';
import 'providers/user_profile_provider.dart';
import 'utils/preferences_helper.dart';
import 'widgets/responsive_utils.dart';

void main() async {
  // Ensure widget binding is initialized
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Supabase with proper error handling
    await SupabaseConfig.initialize();
    if (kDebugMode) {
      print('✅ Supabase initialized successfully');
    }
  } catch (e) {
    if (kDebugMode) {
      print('❌ Supabase initialization error: $e');
      print('⚠️  Continuing without Supabase - check your configuration');
    }
    // Continue without Supabase for development
  }

  try {
    // Initialize SharedPreferences
    await PreferencesHelper.init();
    if (kDebugMode) {
      print('✅ SharedPreferences initialized successfully');
    }
  } catch (e) {
    if (kDebugMode) {
      print('❌ SharedPreferences initialization error: $e');
    }
    // Continue without SharedPreferences
  }

  runApp(const BIMApp());
}

class BIMApp extends StatelessWidget {
  const BIMApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Set system UI overlay style only for mobile platforms
    if (!kIsWeb) {
      try {
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
        );
      } catch (e) {
        print('Warning: Could not set system UI overlay style: $e');
      }
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => FoodCaptureProvider()),
        ChangeNotifierProvider(create: (context) => CalorieLogProvider()),
        ChangeNotifierProvider(create: (context) => UserProfileProvider()),
      ],
      child: Builder(
        builder: (context) {
          try {
            // Initialize ResponsiveUtils
            ResponsiveUtils.init(context);
            print('✅ ResponsiveUtils initialized successfully');
          } catch (e) {
            print('Warning: ResponsiveUtils initialization error: $e');
          }

          return MaterialApp.router(
            title: 'BIM - Body Intelligence & Meals',
            debugShowCheckedModeBanner: false,

            // Theme configuration
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: ThemeMode.system,

            // Router configuration
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
