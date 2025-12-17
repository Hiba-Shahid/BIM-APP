import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:bim_app/services/auth_service.dart';

void main() {
  group('AuthService Tests', () {
    late AuthService authService;

    setUpAll(() {
      SharedPreferences.setMockInitialValues({});
    });

    setUp(() {
      authService = AuthService();
    });

    tearDown(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    });

    group('Authentication Flow', () {
      test('register should return AuthResult', () async {
        final result = await authService.register(
          email: 'test@example.com',
          password: 'password123',
          fullName: 'Test User',
        );

        expect(result, isA<AuthResult>());
        expect(result.success, isA<bool>());
        expect(result.message, isA<String>());
        expect(result.message.isNotEmpty, true);
      });

      test('login should return AuthResult', () async {
        final result = await authService.login(
          email: 'test@example.com',
          password: 'password123',
        );

        expect(result, isA<AuthResult>());
        expect(result.success, isA<bool>());
        expect(result.message, isA<String>());
        expect(result.message.isNotEmpty, true);
      });

      test('logout should clear stored data', () async {
        // Arrange - store some test data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', 'test-token');
        await prefs.setString('user_data', json.encode({'uid': 'test'}));

        // Act
        final result = await authService.logout();

        // Assert
        expect(result, true);
        expect(prefs.getString('auth_token'), isNull);
        expect(prefs.getString('user_data'), isNull);
      });
    });

    group('Session Management', () {
      test('isLoggedIn should return false when no token stored', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();

        final result = await authService.isLoggedIn();
        expect(result, false);
      });

      test('isLoggedIn should return true when token stored', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', 'valid-token');

        final result = await authService.isLoggedIn();
        expect(result, true);
      });

      test('getAuthToken should return stored token', () async {
        const testToken = 'test-auth-token';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', testToken);

        final result = await authService.getAuthToken();
        expect(result, testToken);
      });

      test('getAuthToken should return null when no token stored', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();

        final result = await authService.getAuthToken();
        expect(result, isNull);
      });

      test('getUserData should return stored user data', () async {
        final testUserData = {
          'uid': 'test-uid',
          'email': 'test@example.com',
          'first_name': 'Test',
          'last_name': 'User',
        };

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', json.encode(testUserData));

        final result = await authService.getUserData();
        expect(result, isNotNull);
        expect(result?['uid'], 'test-uid');
        expect(result?['email'], 'test@example.com');
      });

      test('getUserData should return null when no data stored', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();

        final result = await authService.getUserData();
        expect(result, isNull);
      });
    });

    group('AuthResult Class', () {
      test('AuthResult.success should create successful result', () {
        final result = AuthResult.success(
          message: 'Success',
          user: {'uid': 'test'},
          token: 'token123',
        );

        expect(result.success, true);
        expect(result.message, 'Success');
        expect(result.user?['uid'], 'test');
        expect(result.token, 'token123');
        expect(result.errorCode, isNull);
      });

      test('AuthResult.error should create error result', () {
        final result = AuthResult.error(
          message: 'Error occurred',
          errorCode: 400,
        );

        expect(result.success, false);
        expect(result.message, 'Error occurred');
        expect(result.user, isNull);
        expect(result.token, isNull);
        expect(result.errorCode, 400);
      });
    });

    group('Error Handling', () {
      test('should handle malformed user data JSON', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_data', '{invalid-json}');

        final result = await authService.getUserData();
        expect(result, isNull);
      });

      test('should handle empty token gracefully', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', '');

        final result = await authService.isLoggedIn();
        expect(result, false);
      });

      test('should not store password in preferences', () async {
        await authService.login(
          email: 'test@example.com',
          password: 'secretPassword123',
        );

        final prefs = await SharedPreferences.getInstance();
        final allKeys = prefs.getKeys();

        for (final key in allKeys) {
          final value = prefs.getString(key) ?? '';
          expect(value.toLowerCase(), isNot(contains('secretpassword123')));
        }
      });
    });

    group('Network Error Simulation', () {
      test('should handle network errors during registration', () async {
        final result = await authService.register(
          email: 'test@example.com',
          password: 'password123',
          fullName: 'Test User',
        );

        // Should not throw exception and should return AuthResult
        expect(result, isA<AuthResult>());

        // In test environment without actual server, expect failure
        if (!result.success) {
          expect(
            result.message,
            anyOf(
              contains('connect'),
              contains('connection'),
              contains('network'),
              contains('server'),
            ),
          );
        }
      });

      test('should handle network errors during login', () async {
        final result = await authService.login(
          email: 'test@example.com',
          password: 'password123',
        );

        // Should not throw exception and should return AuthResult
        expect(result, isA<AuthResult>());

        // In test environment without actual server, expect failure
        if (!result.success) {
          expect(
            result.message,
            anyOf(
              contains('connect'),
              contains('connection'),
              contains('network'),
              contains('server'),
            ),
          );
        }
      });
    });

    group('Integration Tests', () {
      test('complete authentication flow simulation', () async {
        // 1. Initial state - not logged in
        expect(await authService.isLoggedIn(), false);
        expect(await authService.getUserData(), isNull);
        expect(await authService.getAuthToken(), isNull);

        // 2. Simulate successful authentication by storing data
        final prefs = await SharedPreferences.getInstance();
        const testUserData = {
          'uid': 'user123',
          'email': 'test@example.com',
          'first_name': 'Test',
          'last_name': 'User',
        };

        await prefs.setString('auth_token', 'mock-auth-token');
        await prefs.setString('user_data', json.encode(testUserData));

        // 3. Verify authenticated state
        expect(await authService.isLoggedIn(), true);
        expect(await authService.getAuthToken(), 'mock-auth-token');

        final userData = await authService.getUserData();
        expect(userData?['uid'], 'user123');
        expect(userData?['email'], 'test@example.com');

        // 4. Logout and verify clean state
        final logoutResult = await authService.logout();
        expect(logoutResult, true);

        expect(await authService.isLoggedIn(), false);
        expect(await authService.getUserData(), isNull);
        expect(await authService.getAuthToken(), isNull);
      });
    });
  });
}
