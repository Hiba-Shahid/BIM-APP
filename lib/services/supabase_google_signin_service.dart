import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import 'supabase_auth_service.dart';

/// Google Sign-In Service using Supabase OAuth
/// Replaces the old Firebase Google Sign-In implementation
class SupabaseGoogleSignInService {
  /// Sign in with Google using Supabase OAuth
  /// This replaces the deprecated google_sign_in_web methods
  static Future<AuthResult> signInWithGoogle() async {
    try {
      if (kDebugMode) {
        print('🔐 Starting Google OAuth with Supabase');
      }

      return await supabaseAuthService.signInWithGoogle();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Google OAuth error: $e');
      }
      return AuthResult.error(
        message: 'Google sign-in failed. Please try again.',
      );
    }
  }

  /// Check if user is currently signed in
  static bool get isSignedIn => SupabaseConfig.isSignedIn;

  /// Get current user
  static User? get currentUser => SupabaseConfig.currentUser;

  /// Sign out
  static Future<void> signOut() async {
    await supabaseAuthService.logout();
  }

  /// Initialize the service (no-op for Supabase)
  static Future<void> initialize() async {
    if (kDebugMode) {
      print('✅ Supabase Google OAuth service initialized');
    }
  }

  /// Initialize on app start
  static Future<void> init() async {
    await initialize();
  }

  /// Widget for Google Sign-In Button (Web and Mobile compatible)
  static Widget googleSignInButton({
    required VoidCallback onPressed,
    bool isLoading = false,
    String text = 'Sign in with Google',
    ButtonStyle? style,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: NetworkImage(
                      'https://developers.google.com/identity/images/g-logo.png',
                    ),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
        label: Text(text),
        style: style ??
            ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 1,
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
      ),
    );
  }

  /// Widget for Google Sign-In Button specifically for web
  static Widget googleSignInButtonWeb(BuildContext context) {
    return googleSignInButton(
      onPressed: () async {
        final result = await signInWithGoogle();

        if (result.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Google sign-in successful!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Google sign-in failed: ${result.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
    );
  }

  /// Reset service state (useful for testing)
  static void resetState() {
    if (kDebugMode) {
      print('🔄 Supabase Google OAuth service state reset');
    }
  }
}
