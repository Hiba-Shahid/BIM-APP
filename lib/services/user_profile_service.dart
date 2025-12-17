import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../models/user_profile.dart';

class UserProfileService {
  static const String _profileKey = 'user_profile';
  static const String _authTokenKey = 'auth_token';
  static const String _baseUrl =
      'http://192.168.0.105:8000'; // Updated to use correct IP

  /// Get user profile from local storage
  Future<UserProfile?> getLocalProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = prefs.getString(_profileKey);

      if (profileJson == null) return null;

      final Map<String, dynamic> profileData = json.decode(profileJson);
      return UserProfile.fromJson(profileData);
    } catch (e) {
      print('Error loading local profile: $e');
      return null;
    }
  }

  /// Save user profile to local storage
  Future<bool> saveLocalProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileJson = json.encode(profile.toJson());
      return await prefs.setString(_profileKey, profileJson);
    } catch (e) {
      print('Error saving local profile: $e');
      return false;
    }
  }

  /// Get auth token from local storage
  Future<String?> getAuthToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_authTokenKey);
    } catch (e) {
      print('Error getting auth token: $e');
      return null;
    }
  }

  /// Save auth token to local storage
  Future<bool> saveAuthToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_authTokenKey, token);
    } catch (e) {
      print('Error saving auth token: $e');
      return false;
    }
  }

  /// Clear all user data from local storage
  Future<bool> clearUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_profileKey);
      await prefs.remove(_authTokenKey);

      // Also clear any other user-specific data
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('user_') ||
            key.startsWith('daily_calorie_log_') ||
            key.startsWith('daily_calorie_goal')) {
          await prefs.remove(key);
        }
      }
      return true;
    } catch (e) {
      print('Error clearing user data: $e');
      return false;
    }
  }

  /// Fetch user profile from server
  Future<UserProfile?> fetchProfileFromServer() async {
    try {
      final token = await getAuthToken();
      if (token == null) {
        // Return null instead of throwing error for better UX during onboarding
        print('No authentication token found - user not logged in');
        return null;
      }

      final response = await http.get(
        Uri.parse('$_baseUrl/user/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final profile = UserProfile.fromJson(data['profile']);

        // Save to local storage
        await saveLocalProfile(profile);

        return profile;
      } else if (response.statusCode == 401) {
        throw AuthException('Authentication failed');
      } else {
        throw Exception('Failed to fetch profile: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching profile from server: $e');
      rethrow;
    }
  }

  /// Update user profile on server
  Future<UserProfile> updateProfileOnServer(UserProfile profile) async {
    try {
      final token = await getAuthToken();
      if (token == null) {
        // For new users without authentication, just save locally
        await saveLocalProfile(profile);
        return profile;
      }

      // Create a copy with updated timestamp
      final updatedProfile = profile.copyWith(updatedAt: DateTime.now());

      final response = await http.put(
        Uri.parse('$_baseUrl/user/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'profile': updatedProfile.toJson(),
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final serverProfile = UserProfile.fromJson(data['profile']);

        // Save updated profile to local storage
        await saveLocalProfile(serverProfile);

        return serverProfile;
      } else if (response.statusCode == 401) {
        throw AuthException('Authentication failed');
      } else {
        throw Exception('Failed to update profile: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating profile on server: $e');
      rethrow;
    }
  }

  /// Upload profile picture to server
  Future<String> uploadProfilePicture(File imageFile) async {
    try {
      final token = await getAuthToken();
      if (token == null) {
        // Return local file path for offline use
        print('No authentication token found - saving image locally');
        return imageFile.path;
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/user/profile/picture'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        await http.MultipartFile.fromPath(
          'profile_picture',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return data['imageUrl'];
      } else if (response.statusCode == 401) {
        throw AuthException('Authentication failed');
      } else {
        throw Exception('Failed to upload image: ${response.statusCode}');
      }
    } catch (e) {
      print('Error uploading profile picture: $e');
      rethrow;
    }
  }

  /// Logout user from server (invalidate session)
  Future<bool> logoutFromServer() async {
    try {
      final token = await getAuthToken();
      if (token == null) {
        return true; // Already logged out locally
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/auth/logout'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      // Clear local data regardless of server response
      await clearUserData();

      if (response.statusCode == 200) {
        return true;
      } else {
        print('Server logout failed with status: ${response.statusCode}');
        return true; // Still return true since local data is cleared
      }
    } catch (e) {
      print('Error during logout: $e');
      // Clear local data even if server call fails
      await clearUserData();
      return true;
    }
  }

  /// Update notification settings
  Future<NotificationSettings> updateNotificationSettings(
      NotificationSettings settings) async {
    try {
      // Get current profile
      final currentProfile = await getLocalProfile();
      if (currentProfile == null) {
        throw Exception('No profile found');
      }

      // Update profile with new notification settings
      final updatedProfile = currentProfile.copyWith(
        notificationSettings: settings,
        updatedAt: DateTime.now(),
      );

      // Try to update on server first
      try {
        final serverProfile = await updateProfileOnServer(updatedProfile);
        return serverProfile.notificationSettings;
      } catch (e) {
        // If server update fails, still save locally
        print('Server update failed, saving locally: $e');
        await saveLocalProfile(updatedProfile);
        return settings;
      }
    } catch (e) {
      print('Error updating notification settings: $e');
      rethrow;
    }
  }

  /// Mock data for development/testing
  UserProfile createMockProfile() {
    return UserProfile(
      id: 'mock_user_${DateTime.now().millisecondsSinceEpoch}',
      name: 'John Doe',
      email: 'john.doe@example.com',
      username: 'johndoe',
      dateOfBirth: DateTime(1990, 5, 15),
      height: 175.0, // cm
      weight: 75.0, // kg
      preferredHeightUnit: HeightUnit.cm,
      preferredWeightUnit: WeightUnit.kg,
      dietType: DietType.regular,
      notificationSettings: NotificationSettings(
        dailyCalorieReminders: true,
        mealLoggingReminders: true,
        goalAchievementNotifications: true,
        weeklyProgressReports: false,
        calorieReminderTime: "08:00",
        mealReminderTime: "12:00",
      ),
    );
  }
}

class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  @override
  String toString() => 'AuthException: $message';
}

class ProfileUpdateException implements Exception {
  final String message;

  ProfileUpdateException(this.message);

  @override
  String toString() => 'ProfileUpdateException: $message';
}
