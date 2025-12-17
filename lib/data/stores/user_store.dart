import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_models.dart';
import '../storage/base_storage.dart';

/// Secure storage for user data with encryption
class UserStore extends BaseStorage<User> {
  static const String _keyPrefix = 'user_';
  static const String _currentUserKey = 'current_user_id';
  static const String _authTokensKey = 'auth_tokens';
  static const String _sessionKey = 'user_session';
  static const String _encryptionKey = 'user_encryption_key';

  late SharedPreferences _prefs;
  late String _secretKey;

  @override
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _secretKey = _prefs.getString(_encryptionKey) ?? _generateSecretKey();
    await _prefs.setString(_encryptionKey, _secretKey);
  }

  /// Generate a secret key for encryption
  String _generateSecretKey() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final bytes = utf8.encode('${timestamp}user_secret_salt');
    return sha256.convert(bytes).toString().substring(0, 32);
  }

  /// Encrypt sensitive data
  String _encrypt(String data) {
    final bytes = utf8.encode(data);
    final key = utf8.encode(_secretKey);

    // Simple XOR encryption for demo - use proper encryption in production
    final encrypted = <int>[];
    for (int i = 0; i < bytes.length; i++) {
      encrypted.add(bytes[i] ^ key[i % key.length]);
    }

    return base64.encode(encrypted);
  }

  /// Decrypt sensitive data
  String _decrypt(String encryptedData) {
    final encrypted = base64.decode(encryptedData);
    final key = utf8.encode(_secretKey);

    final decrypted = <int>[];
    for (int i = 0; i < encrypted.length; i++) {
      decrypted.add(encrypted[i] ^ key[i % key.length]);
    }

    return utf8.decode(decrypted);
  }

  Future<StorageResult<User>> create(User item) async {
    try {
      final key = _keyPrefix + item.id;
      final encryptedData = _encrypt(jsonEncode(item.toJson()));

      await _prefs.setString(key, encryptedData);

      // Update current user if this is the first user or if explicitly set
      final currentUserId = await getCurrentUserId();
      if (currentUserId == null) {
        await setCurrentUser(item.id);
      }

      return StorageResult.success(item);
    } catch (e) {
      return StorageResult.failure('Failed to create user: $e');
    }
  }

  Future<StorageResult<User?>> read(String id) async {
    try {
      final key = _keyPrefix + id;
      final encryptedData = _prefs.getString(key);

      if (encryptedData == null) {
        return StorageResult.success(null);
      }

      final decryptedData = _decrypt(encryptedData);
      final json = jsonDecode(decryptedData);
      final user = User.fromJson(json);

      return StorageResult.success(user);
    } catch (e) {
      return StorageResult.failure('Failed to read user: $e');
    }
  }

  Future<StorageResult<User>> update(User item) async {
    try {
      final updatedItem = item.copyWith(updatedAt: DateTime.now());
      final key = _keyPrefix + item.id;
      final encryptedData = _encrypt(jsonEncode(updatedItem.toJson()));

      await _prefs.setString(key, encryptedData);

      return StorageResult.success(updatedItem);
    } catch (e) {
      return StorageResult.failure('Failed to update user: $e');
    }
  }

  @override
  Future<StorageResult<bool>> delete(String id) async {
    try {
      final key = _keyPrefix + id;
      final removed = await _prefs.remove(key);

      // Clear current user if this was the current user
      final currentUserId = await getCurrentUserId();
      if (currentUserId == id) {
        await _prefs.remove(_currentUserKey);
      }

      return StorageResult.success(removed);
    } catch (e) {
      return StorageResult.failure('Failed to delete user: $e');
    }
  }

  Future<StorageResult<List<User>>> list({
    PaginationParams? pagination,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final users = <User>[];
      final keys =
          _prefs.getKeys().where((key) => key.startsWith(_keyPrefix)).toList();

      for (final key in keys) {
        final encryptedData = _prefs.getString(key);
        if (encryptedData != null) {
          try {
            final decryptedData = _decrypt(encryptedData);
            final json = jsonDecode(decryptedData);
            final user = User.fromJson(json);
            users.add(user);
          } catch (e) {
            // Skip corrupted entries
            continue;
          }
        }
      }

      // Apply filters if provided
      var filteredUsers = users;
      if (filters != null) {
        filteredUsers = _applyFilters(users, filters);
      }

      // Apply pagination if provided
      if (pagination != null) {
        final startIndex = (pagination.page - 1) * pagination.limit;
        final endIndex = startIndex + pagination.limit;

        if (startIndex < filteredUsers.length) {
          final endIdx =
              endIndex > filteredUsers.length ? filteredUsers.length : endIndex;
          filteredUsers = filteredUsers.sublist(startIndex, endIdx);
        } else {
          filteredUsers = [];
        }
      }

      return StorageResult.success(filteredUsers);
    } catch (e) {
      return StorageResult.failure('Failed to list users: $e');
    }
  }

  List<User> _applyFilters(List<User> users, Map<String, dynamic> filters) {
    return users.where((user) {
      for (final entry in filters.entries) {
        switch (entry.key) {
          case 'name':
            if (!user.name
                .toLowerCase()
                .contains(entry.value.toString().toLowerCase())) {
              return false;
            }
            break;
          case 'email':
            if (!user.email
                .toLowerCase()
                .contains(entry.value.toString().toLowerCase())) {
              return false;
            }
            break;
          case 'dietType':
            if (user.dietType.name != entry.value.toString()) {
              return false;
            }
            break;
          case 'activityLevel':
            if (user.activityLevel.name != entry.value.toString()) {
              return false;
            }
            break;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<StorageResult<void>> clear() async {
    try {
      final keys =
          _prefs.getKeys().where((key) => key.startsWith(_keyPrefix)).toList();

      for (final key in keys) {
        await _prefs.remove(key);
      }

      // Clear related data
      await _prefs.remove(_currentUserKey);
      await _prefs.remove(_authTokensKey);
      await _prefs.remove(_sessionKey);

      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear user store: $e');
    }
  }

  @override
  Future<bool> exists(String key) async {
    try {
      final keyName = _keyPrefix + key;
      final exists = _prefs.containsKey(keyName);
      return exists;
    } catch (e) {
      return false;
    }
  }

  /// Get the current user ID
  Future<String?> getCurrentUserId() async {
    return _prefs.getString(_currentUserKey);
  }

  /// Set the current user
  Future<StorageResult<void>> setCurrentUser(String userId) async {
    try {
      await _prefs.setString(_currentUserKey, userId);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to set current user: $e');
    }
  }

  /// Get the current user
  Future<StorageResult<User?>> getCurrentUser() async {
    try {
      final userId = await getCurrentUserId();
      if (userId == null) {
        return StorageResult.success(null);
      }

      return await read(userId);
    } catch (e) {
      return StorageResult.failure('Failed to get current user: $e');
    }
  }

  /// Save authentication tokens
  Future<StorageResult<void>> saveAuthTokens(AuthTokens tokens) async {
    try {
      final encryptedData = _encrypt(jsonEncode(tokens.toJson()));
      await _prefs.setString(_authTokensKey, encryptedData);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save auth tokens: $e');
    }
  }

  /// Get authentication tokens
  Future<StorageResult<AuthTokens?>> getAuthTokens() async {
    try {
      final encryptedData = _prefs.getString(_authTokensKey);
      if (encryptedData == null) {
        return StorageResult.success(null);
      }

      final decryptedData = _decrypt(encryptedData);
      final json = jsonDecode(decryptedData);
      final tokens = AuthTokens.fromJson(json);

      return StorageResult.success(tokens);
    } catch (e) {
      return StorageResult.failure('Failed to get auth tokens: $e');
    }
  }

  /// Clear authentication tokens
  Future<StorageResult<void>> clearAuthTokens() async {
    try {
      await _prefs.remove(_authTokensKey);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear auth tokens: $e');
    }
  }

  /// Save user session
  Future<StorageResult<void>> saveSession(UserSession session) async {
    try {
      final encryptedData = _encrypt(jsonEncode(session.toJson()));
      await _prefs.setString(_sessionKey, encryptedData);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to save session: $e');
    }
  }

  /// Get user session
  Future<StorageResult<UserSession?>> getSession() async {
    try {
      final encryptedData = _prefs.getString(_sessionKey);
      if (encryptedData == null) {
        return StorageResult.success(null);
      }

      final decryptedData = _decrypt(encryptedData);
      final json = jsonDecode(decryptedData);
      final session = UserSession.fromJson(json);

      return StorageResult.success(session);
    } catch (e) {
      return StorageResult.failure('Failed to get session: $e');
    }
  }

  /// Clear user session
  Future<StorageResult<void>> clearSession() async {
    try {
      await _prefs.remove(_sessionKey);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear session: $e');
    }
  }

  /// Update user preferences
  Future<StorageResult<User>> updatePreferences(
      String userId, UserPreferences preferences) async {
    try {
      final userResult = await read(userId);
      if (!userResult.isSuccess || userResult.data == null) {
        return StorageResult.failure('User not found');
      }

      final user = userResult.data!;
      final updatedUser = user.copyWith(
        preferences: preferences,
        updatedAt: DateTime.now(),
      );

      return await update(updatedUser);
    } catch (e) {
      return StorageResult.failure('Failed to update preferences: $e');
    }
  }

  /// Check if authentication tokens are valid
  Future<bool> isAuthenticated() async {
    try {
      final tokensResult = await getAuthTokens();
      if (!tokensResult.isSuccess || tokensResult.data == null) {
        return false;
      }

      final tokens = tokensResult.data!;
      return tokens.isValid;
    } catch (e) {
      return false;
    }
  }

  /// Logout user by clearing all session data
  Future<StorageResult<void>> logout() async {
    try {
      await clearAuthTokens();
      await clearSession();
      await _prefs.remove(_currentUserKey);
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to logout: $e');
    }
  }

  // BaseStorage interface implementations
  @override
  Future<void> save(String key, User item) async {
    await create(item);
  }

  @override
  Future<User?> get(String key) async {
    final result = await read(key);
    return result.isSuccess ? result.data : null;
  }

  @override
  Future<List<String>> getAllKeys() async {
    final keys = _prefs
        .getKeys()
        .where((key) => key.startsWith(_keyPrefix) && key != _currentUserKey)
        .map((key) => key.substring(_keyPrefix.length))
        .toList();
    return keys;
  }

  @override
  Future<void> close() async {
    // SharedPreferences doesn't need explicit closing
  }
}
