import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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

/// Authentication service for handling login, register, and token management
class AuthService {
  static const String _baseUrl = 'http://192.168.0.107:8000';
  static const String _authTokenKey = 'auth_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';

  /// Register a new user
  Future<AuthResult> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    bool termsAccepted = true,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'first_name': fullName.split(' ').first,
          'last_name':
              fullName.split(' ').length > 1 ? fullName.split(' ').last : '',
          'phone': phone,
          'terms_accepted': termsAccepted,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Backend returns: { success, message, user, tokens: { access_token, refresh_token, expires_in } }
        if (data['tokens'] != null && data['tokens']['access_token'] != null) {
          await _saveTokens(
              data['tokens']['access_token'], data['tokens']['refresh_token']);
          await _saveUserData(data['user']);
        }

        return AuthResult.success(
          message: data['message'] ?? 'Registration successful',
          user: data['user'],
          token: data['tokens']?['access_token'],
        );
      } else {
        // Handle validation errors and other server errors
        String errorMessage = 'Registration failed';

        if (data != null) {
          // Try different error message formats
          if (data['detail'] is String) {
            errorMessage = data['detail'];
          } else if (data['detail'] is Map &&
              data['detail']['message'] != null) {
            errorMessage = data['detail']['message'];
          } else if (data['message'] != null) {
            errorMessage = data['message'];
          } else if (data['error'] != null) {
            if (data['error'] is String) {
              errorMessage = data['error'];
            } else if (data['error'] is Map &&
                data['error']['message'] != null) {
              errorMessage = data['error']['message'];
            }
          }
        }

        return AuthResult.error(
          message: errorMessage,
          errorCode: response.statusCode,
        );
      }
    } catch (e) {
      String userFriendlyMessage =
          'Unable to connect to server. Please check your internet connection and try again.';
      if (e.toString().contains('SocketException')) {
        userFriendlyMessage =
            'Cannot reach the server. Please check your connection.';
      } else if (e.toString().contains('TimeoutException')) {
        userFriendlyMessage = 'Connection timeout. Please try again.';
      }
      print('Registration error: $e'); // Log detailed error
      return AuthResult.error(
        message: userFriendlyMessage,
        errorCode: 0,
      );
    }
  }

  /// Login user
  Future<AuthResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'remember_me': rememberMe,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Backend returns: { success, message, user, tokens: { access_token, refresh_token, expires_in } }
        if (data['tokens'] != null && data['tokens']['access_token'] != null) {
          await _saveTokens(
              data['tokens']['access_token'], data['tokens']['refresh_token']);
          await _saveUserData(data['user']);
        }

        return AuthResult.success(
          message: data['message'] ?? 'Login successful',
          user: data['user'],
          token: data['tokens']?['access_token'],
        );
      } else {
        // Handle validation errors and other server errors
        String errorMessage = 'Login failed';

        if (data != null) {
          // Try different error message formats
          if (data['detail'] is String) {
            errorMessage = data['detail'];
          } else if (data['detail'] is Map &&
              data['detail']['message'] != null) {
            errorMessage = data['detail']['message'];
          } else if (data['message'] != null) {
            errorMessage = data['message'];
          } else if (data['error'] != null) {
            if (data['error'] is String) {
              errorMessage = data['error'];
            } else if (data['error'] is Map &&
                data['error']['message'] != null) {
              errorMessage = data['error']['message'];
            }
          }
        }

        return AuthResult.error(
          message: errorMessage,
          errorCode: response.statusCode,
        );
      }
    } catch (e) {
      String userFriendlyMessage =
          'Unable to connect to server. Please check your internet connection and try again.';
      if (e.toString().contains('SocketException')) {
        userFriendlyMessage =
            'Cannot reach the server. Please check your connection.';
      } else if (e.toString().contains('TimeoutException')) {
        userFriendlyMessage = 'Connection timeout. Please try again.';
      }
      print('Login error: $e'); // Log detailed error
      return AuthResult.error(
        message: userFriendlyMessage,
        errorCode: 0,
      );
    }
  }

  /// Logout user
  Future<bool> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_authTokenKey);
      await prefs.remove(_refreshTokenKey);
      await prefs.remove(_userDataKey);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    try {
      final token = await getAuthToken();
      return token != null && token.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get stored auth token
  Future<String?> getAuthToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_authTokenKey);
    } catch (e) {
      return null;
    }
  }

  /// Get stored user data
  Future<Map<String, dynamic>?> getUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataJson = prefs.getString(_userDataKey);
      if (userDataJson != null) {
        return json.decode(userDataJson);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Save auth tokens
  Future<void> _saveTokens(String? accessToken, String? refreshToken) async {
    final prefs = await SharedPreferences.getInstance();
    if (accessToken != null) {
      await prefs.setString(_authTokenKey, accessToken);
    }
    if (refreshToken != null) {
      await prefs.setString(_refreshTokenKey, refreshToken);
    }
  }

  /// Save user data
  Future<void> _saveUserData(Map<String, dynamic>? userData) async {
    if (userData != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userDataKey, json.encode(userData));
    }
  }
}

/// Singleton instance for easy access
final authService = AuthService();
