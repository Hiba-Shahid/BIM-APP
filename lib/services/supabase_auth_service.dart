import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Result class for authentication operations
class AuthResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? user;
  final String? token;
  final int? errorCode;

  AuthResult._({
    required this.success,
    required this.message,
    this.user,
    this.token,
    this.errorCode,
  });

  factory AuthResult.success({
    required String message,
    Map<String, dynamic>? user,
    String? token,
  }) {
    return AuthResult._(
      success: true,
      message: message,
      user: user,
      token: token,
    );
  }

  factory AuthResult.error({
    required String message,
    int? errorCode,
  }) {
    return AuthResult._(
      success: false,
      message: message,
      errorCode: errorCode,
    );
  }
}

/// Supabase Authentication Service
/// Handles email/password auth, Google Sign-In, and session management
class SupabaseAuthService {
  static const String _userDataKey = 'supabase_user_data';
  static const String _sessionDataKey = 'supabase_session_data';

  /// Register a new user with email and password
  Future<AuthResult> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    bool termsAccepted = true,
  }) async {
    try {
      if (kDebugMode) {
        print('🔐 Registering user with Supabase: $email');
      }

      final response = await supabaseAuth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'first_name': fullName.split(' ').first,
          'last_name': fullName.split(' ').length > 1
              ? fullName.split(' ').skip(1).join(' ')
              : '',
          'phone': phone,
          'terms_accepted': termsAccepted,
          'created_at': DateTime.now().toIso8601String(),
        },
      );

      if (response.user != null) {
        final userData = {
          'uid': response.user!.id,
          'email': response.user!.email,
          'full_name': fullName,
          'email_verified': response.user!.emailConfirmedAt != null,
          'provider': 'email',
          'created_at': DateTime.now().toIso8601String(),
        };

        // Save user data locally
        await _saveUserData(userData);

        // Save session data
        if (response.session != null) {
          await _saveSessionData(response.session!);
        }

        if (kDebugMode) {
          print('✅ User registered successfully');
        }

        return AuthResult.success(
          message: response.user!.emailConfirmedAt == null
              ? 'Registration successful! Please check your email to verify your account.'
              : 'Registration successful!',
          user: userData,
          token: response.session?.accessToken,
        );
      } else {
        return AuthResult.error(
          message: 'Registration failed. Please try again.',
        );
      }
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('❌ Supabase Auth Error: ${e.message}');
      }

      String userMessage;
      switch (e.message) {
        case 'User already registered':
          userMessage = 'An account with this email already exists.';
          break;
        case 'Password should be at least 6 characters':
          userMessage = 'Password must be at least 6 characters long.';
          break;
        case 'Invalid email':
          userMessage = 'Please enter a valid email address.';
          break;
        default:
          userMessage = e.message;
      }

      return AuthResult.error(message: userMessage);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Registration error: $e');
      }
      return AuthResult.error(
        message: 'Network error. Please check your connection and try again.',
      );
    }
  }

  /// Sign in with email and password
  Future<AuthResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      if (kDebugMode) {
        print('🔐 Signing in with Supabase: $email');
      }

      final response = await supabaseAuth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        final userData = {
          'uid': response.user!.id,
          'email': response.user!.email,
          'full_name': response.user!.userMetadata?['full_name'] ??
              '${response.user!.userMetadata?['first_name'] ?? ''} ${response.user!.userMetadata?['last_name'] ?? ''}'
                  .trim(),
          'email_verified': response.user!.emailConfirmedAt != null,
          'provider': 'email',
          'last_login': DateTime.now().toIso8601String(),
        };

        // Save user data locally
        await _saveUserData(userData);

        // Save session data
        if (response.session != null) {
          await _saveSessionData(response.session!);
        }

        if (kDebugMode) {
          print('✅ User signed in successfully');
        }

        return AuthResult.success(
          message: 'Welcome back!',
          user: userData,
          token: response.session?.accessToken,
        );
      } else {
        return AuthResult.error(
          message: 'Login failed. Please check your credentials.',
        );
      }
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('❌ Supabase Auth Error: ${e.message}');
      }

      String userMessage;
      switch (e.message) {
        case 'Invalid login credentials':
          userMessage = 'Invalid email or password. Please try again.';
          break;
        case 'Email not confirmed':
          userMessage = 'Please verify your email before signing in.';
          break;
        case 'Too many requests':
          userMessage =
              'Too many login attempts. Please wait before trying again.';
          break;
        default:
          userMessage = e.message;
      }

      return AuthResult.error(message: userMessage);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Login error: $e');
      }
      return AuthResult.error(
        message: 'Network error. Please check your connection and try again.',
      );
    }
  }

  /// Sign in with Google OAuth
  Future<AuthResult> signInWithGoogle() async {
    try {
      if (kDebugMode) {
        print('🔐 Signing in with Google via Supabase');
      }

      final response = await supabaseAuth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : 'io.supabase.bimapp://auth/callback',
        authScreenLaunchMode: LaunchMode.externalApplication,
      );

      if (response) {
        // Wait for auth state change
        await for (final state in supabaseAuth.onAuthStateChange) {
          if (state.event == AuthChangeEvent.signedIn &&
              state.session != null) {
            final user = state.session!.user;
            final userData = {
              'uid': user.id,
              'email': user.email,
              'full_name': user.userMetadata?['full_name'] ??
                  user.userMetadata?['name'] ??
                  'Google User',
              'email_verified': true, // Google emails are always verified
              'provider': 'google',
              'avatar_url': user.userMetadata?['avatar_url'],
              'last_login': DateTime.now().toIso8601String(),
            };

            // Save user data locally
            await _saveUserData(userData);
            await _saveSessionData(state.session!);

            if (kDebugMode) {
              print('✅ Google sign-in successful');
            }

            return AuthResult.success(
              message: 'Welcome!',
              user: userData,
              token: state.session!.accessToken,
            );
          }
        }
      }

      return AuthResult.error(
          message: 'Google sign-in was cancelled or failed.');
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('❌ Google Sign-In Error: ${e.message}');
      }
      return AuthResult.error(message: e.message);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Google Sign-In Error: $e');
      }
      return AuthResult.error(
        message: 'Google sign-in failed. Please try again.',
      );
    }
  }

  /// Sign out user
  Future<AuthResult> logout() async {
    try {
      if (kDebugMode) {
        print('🚪 Signing out user');
      }

      await supabaseAuth.signOut();

      // Clear local data
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userDataKey);
      await prefs.remove(_sessionDataKey);

      if (kDebugMode) {
        print('✅ User signed out successfully');
      }

      return AuthResult.success(message: 'Signed out successfully');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign out error: $e');
      }
      return AuthResult.error(message: 'Sign out failed');
    }
  }

  /// Check if user is currently signed in
  Future<bool> isLoggedIn() async {
    try {
      final session = supabaseAuth.currentSession;
      final user = supabaseAuth.currentUser;
      return session != null && user != null;
    } catch (e) {
      return false;
    }
  }

  /// Get current user data
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      // First try to get from current session
      final user = supabaseAuth.currentUser;
      if (user != null) {
        return {
          'uid': user.id,
          'email': user.email,
          'full_name':
              user.userMetadata?['full_name'] ?? user.userMetadata?['name'],
          'email_verified': user.emailConfirmedAt != null,
          'provider': user.appMetadata['provider'] ?? 'email',
          'avatar_url': user.userMetadata?['avatar_url'],
        };
      }

      // Fallback to local storage
      final prefs = await SharedPreferences.getInstance();
      final userDataJson = prefs.getString(_userDataKey);
      if (userDataJson != null) {
        return json.decode(userDataJson);
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting user data: $e');
      }
      return null;
    }
  }

  /// Get current auth token
  Future<String?> getAuthToken() async {
    try {
      final session = supabaseAuth.currentSession;
      return session?.accessToken;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting auth token: $e');
      }
      return null;
    }
  }

  /// Refresh current session
  Future<void> refreshSession() async {
    try {
      final session = await supabaseAuth.refreshSession();
      if (session.session != null) {
        await _saveSessionData(session.session!);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error refreshing session: $e');
      }
    }
  }

  /// Send password reset email
  Future<AuthResult> resetPassword(String email) async {
    try {
      await supabaseAuth.resetPasswordForEmail(email);
      return AuthResult.success(
        message: 'Password reset email sent. Check your inbox.',
      );
    } on AuthException catch (e) {
      return AuthResult.error(message: e.message);
    } catch (e) {
      return AuthResult.error(
        message: 'Failed to send reset email. Please try again.',
      );
    }
  }

  /// Listen to auth state changes
  Stream<AuthState> get authStateChanges => supabaseAuth.onAuthStateChange;

  /// Save user data to local storage
  Future<void> _saveUserData(Map<String, dynamic> userData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userDataKey, json.encode(userData));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving user data: $e');
      }
    }
  }

  /// Save session data to local storage
  Future<void> _saveSessionData(Session session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionData = {
        'access_token': session.accessToken,
        'refresh_token': session.refreshToken,
        'expires_at': session.expiresAt,
        'token_type': session.tokenType,
      };
      await prefs.setString(_sessionDataKey, json.encode(sessionData));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving session data: $e');
      }
    }
  }
}

/// Global auth service instance
final supabaseAuthService = SupabaseAuthService();
