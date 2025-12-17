import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase configuration and initialization
class SupabaseConfig {
  // Using your actual Supabase project credentials
  static const String _supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://cjuznxgxudnzmvaiotwr.supabase.co',
  );

  static const String _supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNqdXpueGd4dWRuem12YWlvdHdyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU0NTMyMTQsImV4cCI6MjA4MTAyOTIxNH0.kF7vpAkfM79B3tIiH4KDjocpKy1IBV6WBIkLiBD2WkM',
  );

  /// Initialize Supabase
  static Future<void> initialize() async {
    try {
      if (kDebugMode) {
        print('🔧 Initializing Supabase...');
        print('📍 URL: $_supabaseUrl');
        print('🔑 Anon Key: ${_supabaseAnonKey.substring(0, 20)}...');
      }

      await Supabase.initialize(
        url: _supabaseUrl,
        anonKey: _supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
          autoRefreshToken: true,
        ),
        // Add storage options for better session persistence
        storageOptions: const StorageClientOptions(
          retryAttempts: 3,
        ),
        // Add realtime options if needed
        realtimeClientOptions: const RealtimeClientOptions(
          logLevel: RealtimeLogLevel.info,
        ),
      );

      if (kDebugMode) {
        print('✅ Supabase initialized successfully');
        print('🔗 Client initialized successfully');
      }

      // Test the connection
      await _testConnection();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Supabase initialization error: $e');
        if (e.toString().contains('Failed to fetch')) {
          print(
              '🌐 Network Error: Check your internet connection and Supabase URL');
          print(
              '🔧 CORS Error: Ensure your domain is added to Supabase Auth settings');
        }
        if (e.toString().contains('Invalid API key')) {
          print('🔑 API Key Error: Check your Supabase anon key');
        }
      }
      rethrow;
    }
  }

  /// Test Supabase connection
  static Future<void> _testConnection() async {
    try {
      if (kDebugMode) {
        print('🧪 Testing Supabase connection...');
      }

      // Simple test to verify the connection works
      final response = await client.auth.getUser();

      if (kDebugMode) {
        print('✅ Connection test successful');
        if (response.user != null) {
          print('👤 Existing user found: ${response.user!.email}');
        } else {
          print('👤 No existing user session');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Connection test failed (this may be normal): $e');
      }
      // Don't rethrow - this is just a test
    }
  }

  /// Get Supabase client instance
  static SupabaseClient get client => Supabase.instance.client;

  /// Get auth instance
  static GoTrueClient get auth => client.auth;

  /// Get database instance
  static PostgrestClient get database => client.rest;

  /// Check if Supabase is initialized
  static bool get isInitialized => Supabase.instance.isInitialized;

  /// Get current user
  static User? get currentUser => auth.currentUser;

  /// Check if user is signed in
  static bool get isSignedIn => currentUser != null;

  /// Get current session
  static Session? get currentSession => auth.currentSession;

  /// Sign out current user
  static Future<void> signOut() async {
    try {
      await auth.signOut();
      if (kDebugMode) {
        print('✅ User signed out successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign out error: $e');
      }
      rethrow;
    }
  }

  /// Debug network connectivity
  static Future<bool> checkNetworkConnectivity() async {
    try {
      if (kDebugMode) {
        print('🌐 Checking network connectivity to Supabase...');
      }

      // Try to reach the Supabase REST endpoint
      await client.rest.from('_health').select().limit(1);

      if (kDebugMode) {
        print('✅ Network connectivity OK');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Network connectivity failed: $e');
        if (e.toString().contains('CORS')) {
          print(
              '🔧 CORS Issue: Add your domain to Supabase Authentication > Settings > Site URL');
        }
      }
      return false;
    }
  }

  /// Get access token
  static String? get accessToken => currentSession?.accessToken;

  /// Listen to auth state changes
  static Stream<AuthState> get authStateChanges => auth.onAuthStateChange;
}

/// Convenience getters for commonly used instances
SupabaseClient get supabase => SupabaseConfig.client;
GoTrueClient get supabaseAuth => SupabaseConfig.auth;
