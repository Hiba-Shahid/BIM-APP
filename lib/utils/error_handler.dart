import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Comprehensive error handling system for production
class ErrorHandler {
  static final ErrorHandler _instance = ErrorHandler._internal();
  factory ErrorHandler() => _instance;
  ErrorHandler._internal();

  // Error reporting callback
  void Function(Object error, StackTrace stackTrace)? onErrorReported;

  /// Initialize error handling system
  static void init({
    void Function(Object error, StackTrace stackTrace)? onErrorReported,
  }) {
    final instance = ErrorHandler();
    instance.onErrorReported = onErrorReported;

    // Setup Flutter error handling
    FlutterError.onError = (FlutterErrorDetails details) {
      instance._handleFlutterError(details);
    };

    // Setup platform dispatcher error handling
    PlatformDispatcher.instance.onError = (error, stack) {
      instance._handlePlatformError(error, stack);
      return true;
    };
  }

  /// Handle Flutter framework errors
  void _handleFlutterError(FlutterErrorDetails details) {
    // Log error
    debugPrint('Flutter Error: ${details.exception}');
    debugPrint('Stack Trace: ${details.stack}');

    // Report to crash analytics in production
    if (kReleaseMode && onErrorReported != null) {
      onErrorReported!(details.exception, details.stack ?? StackTrace.empty);
    }

    // Show error in debug mode
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  }

  /// Handle platform-specific errors
  bool _handlePlatformError(Object error, StackTrace stack) {
    // Log error
    debugPrint('Platform Error: $error');
    debugPrint('Stack Trace: $stack');

    // Report to crash analytics in production
    if (kReleaseMode && onErrorReported != null) {
      onErrorReported!(error, stack);
    }

    return true;
  }

  /// Handle and categorize specific errors
  static AppError handleError(dynamic error) {
    if (error is NetworkError) {
      return error;
    } else if (error is StorageError) {
      return error;
    } else if (error is ValidationError) {
      return error;
    } else if (error is AuthenticationError) {
      return error;
    } else {
      return UnknownError(
        message: 'An unexpected error occurred',
        originalError: error,
      );
    }
  }

  /// Show error dialog to user
  static void showErrorDialog(
    BuildContext context,
    AppError error, {
    VoidCallback? onRetry,
  }) {
    showDialog(
      context: context,
      builder: (context) => ErrorDialog(
        error: error,
        onRetry: onRetry,
      ),
    );
  }

  /// Show error snackbar
  static void showErrorSnackbar(
    BuildContext context,
    AppError error, {
    VoidCallback? onRetry,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.userMessage),
        backgroundColor: Colors.red,
        action: onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }
}

/// Base class for application errors
abstract class AppError implements Exception {
  final String message;
  final String userMessage;
  final dynamic originalError;

  AppError({
    required this.message,
    required this.userMessage,
    this.originalError,
  });

  @override
  String toString() => message;
}

/// Network-related errors
class NetworkError extends AppError {
  NetworkError({
    required super.message,
    String? userMessage,
    super.originalError,
  }) : super(
          userMessage: userMessage ?? 'Network connection issue',
        );

  factory NetworkError.noConnection() => NetworkError(
        message: 'No internet connection',
        userMessage: 'Please check your internet connection and try again',
      );

  factory NetworkError.timeout() => NetworkError(
        message: 'Request timeout',
        userMessage: 'Request timed out. Please try again',
      );

  factory NetworkError.serverError(int statusCode) => NetworkError(
        message: 'Server error: $statusCode',
        userMessage: 'Server is currently unavailable. Please try again later',
      );
}

/// Storage-related errors
class StorageError extends AppError {
  StorageError({
    required super.message,
    String? userMessage,
    super.originalError,
  }) : super(
          userMessage: userMessage ?? 'Storage operation failed',
        );

  factory StorageError.insufficientSpace() => StorageError(
        message: 'Insufficient storage space',
        userMessage: 'Not enough storage space. Please free up some space',
      );

  factory StorageError.permissionDenied() => StorageError(
        message: 'Storage permission denied',
        userMessage: 'Storage permission is required for this operation',
      );

  factory StorageError.corruptedData() => StorageError(
        message: 'Corrupted data detected',
        userMessage: 'Data corruption detected. App data will be reset',
      );
}

/// Validation errors
class ValidationError extends AppError {
  final Map<String, String> fieldErrors;

  ValidationError({
    required super.message,
    String? userMessage,
    this.fieldErrors = const {},
    super.originalError,
  }) : super(
          userMessage: userMessage ?? 'Please check your input',
        );

  factory ValidationError.requiredField(String fieldName) => ValidationError(
        message: 'Required field: $fieldName',
        userMessage: 'Please fill in all required fields',
        fieldErrors: {fieldName: 'This field is required'},
      );

  factory ValidationError.invalidFormat(String fieldName) => ValidationError(
        message: 'Invalid format: $fieldName',
        userMessage: 'Please enter a valid format',
        fieldErrors: {fieldName: 'Invalid format'},
      );
}

/// Authentication errors
class AuthenticationError extends AppError {
  AuthenticationError({
    required super.message,
    String? userMessage,
    super.originalError,
  }) : super(
          userMessage: userMessage ?? 'Authentication failed',
        );

  factory AuthenticationError.invalidCredentials() => AuthenticationError(
        message: 'Invalid credentials',
        userMessage: 'Invalid email or password',
      );

  factory AuthenticationError.sessionExpired() => AuthenticationError(
        message: 'Session expired',
        userMessage: 'Your session has expired. Please log in again',
      );
}

/// Unknown/Generic errors
class UnknownError extends AppError {
  UnknownError({
    required super.message,
    String? userMessage,
    super.originalError,
  }) : super(
          userMessage: userMessage ?? 'An unexpected error occurred',
        );
}

/// Error dialog widget
class ErrorDialog extends StatelessWidget {
  final AppError error;
  final VoidCallback? onRetry;

  const ErrorDialog({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.error, color: Colors.red),
          SizedBox(width: 8),
          Text('Error'),
        ],
      ),
      content: Text(error.userMessage),
      actions: [
        if (onRetry != null)
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onRetry!();
            },
            child: const Text('Retry'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

/// Network connectivity checker
class ConnectivityChecker {
  static final Connectivity _connectivity = Connectivity();

  /// Check current connectivity status
  static Future<bool> isConnected() async {
    final List<ConnectivityResult> result =
        await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  /// Listen to connectivity changes
  static Stream<List<ConnectivityResult>> get connectivityStream =>
      _connectivity.onConnectivityChanged;

  /// Check if specific operation requires internet
  static Future<void> checkConnectivityForOperation({
    required VoidCallback onConnected,
    required VoidCallback onDisconnected,
  }) async {
    if (await isConnected()) {
      onConnected();
    } else {
      onDisconnected();
    }
  }
}

/// Safe operation wrapper for async operations
class SafeOperation {
  /// Execute operation with error handling
  static Future<T?> execute<T>({
    required Future<T> Function() operation,
    void Function(AppError error)? onError,
    T? fallbackValue,
  }) async {
    try {
      return await operation();
    } catch (error, stackTrace) {
      final appError = ErrorHandler.handleError(error);

      // Log error
      debugPrint('SafeOperation Error: $error');
      debugPrint('Stack Trace: $stackTrace');

      // Handle error
      onError?.call(appError);

      return fallbackValue;
    }
  }

  /// Execute operation with retry logic
  static Future<T?> executeWithRetry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 1),
    void Function(AppError error)? onError,
    T? fallbackValue,
  }) async {
    int attempts = 0;

    while (attempts < maxRetries) {
      try {
        return await operation();
      } catch (error) {
        attempts++;

        if (attempts >= maxRetries) {
          final appError = ErrorHandler.handleError(error);
          onError?.call(appError);
          return fallbackValue;
        }

        await Future.delayed(retryDelay);
      }
    }

    return fallbackValue;
  }
}
