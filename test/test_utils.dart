import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mockito/mockito.dart';

import 'package:bim_app/providers/food_capture_provider.dart';
import 'package:bim_app/providers/calorie_log_provider.dart';
import 'package:bim_app/providers/user_profile_provider.dart';

// Mock classes for testing
class MockNavigatorObserver extends Mock implements NavigatorObserver {}

/// Test utilities for widget testing
class TestUtils {
  /// Create a test app with providers and routing
  static Widget createTestApp({
    required Widget home,
    List<NavigatorObserver>? navigatorObservers,
    ThemeData? theme,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<FoodCaptureProvider>(
          create: (_) => FoodCaptureProvider(),
        ),
        ChangeNotifierProvider<CalorieLogProvider>(
          create: (_) => CalorieLogProvider(),
        ),
        ChangeNotifierProvider<UserProfileProvider>(
          create: (_) => UserProfileProvider(),
        ),
      ],
      child: MaterialApp(
        home: home,
        theme: theme ?? ThemeData.light(),
        navigatorObservers: navigatorObservers ?? [],
      ),
    );
  }

  /// Create a test app with full router setup
  static Widget createTestAppWithRouter({
    String initialRoute = '/',
    List<NavigatorObserver>? navigatorObservers,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<FoodCaptureProvider>(
          create: (_) => FoodCaptureProvider(),
        ),
        ChangeNotifierProvider<CalorieLogProvider>(
          create: (_) => CalorieLogProvider(),
        ),
        ChangeNotifierProvider<UserProfileProvider>(
          create: (_) => UserProfileProvider(),
        ),
      ],
      child: MaterialApp(
        initialRoute: initialRoute,
        navigatorObservers: navigatorObservers ?? [],
        routes: {
          '/': (context) => const MockHomeScreen(),
          '/login': (context) => const MockLoginScreen(),
          '/onboarding': (context) => const MockOnboardingScreen(),
          '/profile': (context) => const MockProfileScreen(),
          '/camera': (context) => const MockCameraScreen(),
          '/food-log': (context) => const MockFoodLogScreen(),
        },
      ),
    );
  }

  /// Wait for all animations and microtasks to complete
  static Future<void> pumpAndSettleWithDelay(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await Future.delayed(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
  }

  /// Find text with retry logic
  static Future<Finder> findTextWithRetry(
    WidgetTester tester,
    String text, {
    int maxRetries = 3,
    Duration delay = const Duration(milliseconds: 100),
  }) async {
    for (int i = 0; i < maxRetries; i++) {
      final finder = find.text(text);
      if (finder.evaluate().isNotEmpty) {
        return finder;
      }
      await Future.delayed(delay);
      await tester.pump();
    }
    throw Exception('Text "$text" not found after $maxRetries retries');
  }

  /// Test responsive behavior at different screen sizes
  static Future<void> testResponsiveLayout(
    WidgetTester tester,
    Widget widget,
    List<Size> screenSizes,
  ) async {
    for (final size in screenSizes) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();
      
      // Add assertions here for responsive behavior
      expect(find.byWidget(widget), findsOneWidget);
    }
  }

  /// Common screen sizes for responsive testing
  static const List<Size> commonScreenSizes = [
    Size(320, 568), // iPhone SE
    Size(375, 667), // iPhone 8
    Size(414, 896), // iPhone 11
    Size(768, 1024), // iPad Portrait
    Size(1024, 768), // iPad Landscape
    Size(360, 640), // Android Small
    Size(412, 732), // Android Medium
    Size(480, 854), // Android Large
  ];
}

// Mock screens for testing navigation
class MockHomeScreen extends StatelessWidget {
  const MockHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Home Screen')),
    );
  }
}

class MockLoginScreen extends StatelessWidget {
  const MockLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Login Screen'),
          TextFormField(key: const Key('email_field')),
          TextFormField(key: const Key('password_field')),
          ElevatedButton(
            key: const Key('login_button'),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }
}

class MockOnboardingScreen extends StatelessWidget {
  const MockOnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Onboarding Screen'),
          ElevatedButton(
            key: const Key('next_button'),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
            child: const Text('Next'),
          ),
        ],
      ),
    );
  }
}

class MockProfileScreen extends StatelessWidget {
  const MockProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Column(
        children: [
          const Text('Profile Screen'),
          ElevatedButton(
            key: const Key('edit_profile_button'),
            onPressed: () {},
            child: const Text('Edit Profile'),
          ),
          ElevatedButton(
            key: const Key('logout_button'),
            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class MockCameraScreen extends StatelessWidget {
  const MockCameraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camera')),
      body: Column(
        children: [
          const Text('Camera Screen'),
          ElevatedButton(
            key: const Key('capture_button'),
            onPressed: () {},
            child: const Text('Capture'),
          ),
          ElevatedButton(
            key: const Key('gallery_button'),
            onPressed: () {},
            child: const Text('Gallery'),
          ),
        ],
      ),
    );
  }
}

class MockFoodLogScreen extends StatelessWidget {
  const MockFoodLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Food Log')),
      body: Column(
        children: [
          const Text('Food Log Screen'),
          ElevatedButton(
            key: const Key('add_food_button'),
            onPressed: () => Navigator.pushNamed(context, '/camera'),
            child: const Text('Add Food'),
          ),
          Expanded(
            child: ListView(
              children: const [
                ListTile(title: Text('Breakfast')),
                ListTile(title: Text('Lunch')),
                ListTile(title: Text('Dinner')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom matchers for testing
class CustomMatchers {
  /// Matcher for checking if a widget is visible
  static Matcher isVisible() {
    return _IsVisibleMatcher();
  }

  /// Matcher for checking loading state
  static Matcher isLoading() {
    return isA<CircularProgressIndicator>();
  }
}

class _IsVisibleMatcher extends Matcher {
  @override
  bool matches(item, Map matchState) {
    if (item is Finder) {
      return item.evaluate().isNotEmpty;
    }
    return false;
  }

  @override
  Description describe(Description description) {
    return description.add('is visible');
  }
}