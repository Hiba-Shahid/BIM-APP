import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/primary_button.dart';
import '../../router/app_routes.dart';
import '../../services/supabase_auth_service.dart';
import '../../services/supabase_google_signin_service.dart';
import '../../services/onboarding_data_service.dart';
import '../../services/user_profile_service.dart';
import '../../data/data_manager.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String? _emailError;
  String? _passwordError;
  String? _loginError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _validateFields() {
    setState(() {
      _emailError = _validateEmail(_emailController.text);
      _passwordError = _validatePassword(_passwordController.text);
    });
  }

  String? _validateEmail(String value) {
    if (value.isEmpty) {
      return 'Please enter your email';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  bool get _isFormValid {
    return _emailError == null &&
        _passwordError == null &&
        _emailController.text.isNotEmpty &&
        _passwordController.text.isNotEmpty;
  }

  void _signIn() async {
    _validateFields();

    if (!_isFormValid) return;

    setState(() {
      _isLoading = true;
      _loginError = null;
    });

    // Call Supabase authentication service
    final result = await supabaseAuthService.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      rememberMe: false,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (result.success) {
        // Save email to SharedPreferences for use in profile
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('login_email', _emailController.text.trim());
        } catch (e) {
          print('Error saving email: $e');
        }

        // Try to load existing onboarding data first
        try {
          await DataManager.instance.ensureInitialized();
          final onboardingProgressResult = await DataManager.instance.onboardingStore.getProgress('user_1');
          
          // Only populate from profile if onboarding data doesn't exist or is empty
          if (onboardingProgressResult.data == null || onboardingProgressResult.data!.steps.isEmpty) {
            final userProfileService = UserProfileService();
            final profile = await userProfileService.getLocalProfile();
            if (profile != null) {
              // User has an existing profile but no onboarding data, populate onboarding with their data
              await OnboardingDataService().populateOnboardingFromProfile(profile);
            }
          } else {
            print('✓ Existing onboarding data found, keeping it');
          }
        } catch (e) {
          print('Could not load onboarding data: $e');
          // Try to populate from profile as fallback
          try {
            final userProfileService = UserProfileService();
            final profile = await userProfileService.getLocalProfile();
            if (profile != null) {
              await OnboardingDataService().populateOnboardingFromProfile(profile);
            }
          } catch (e2) {
            print('Could not load profile for onboarding population: $e2');
          }
        }

        // Success - navigate to onboarding
        if (mounted) {
          context.go(AppRoutes.onboardingStep1);
        }
      } else {
        // Show error message
        setState(() {
          _loginError = result.message;
        });
      }
    }
  }

  void _forgotPassword() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forgot Password'),
        content: const Text(
            'Password reset functionality would be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _signInWithGoogle() async {
    setState(() {
      _isGoogleLoading = true;
      _loginError = null; // Clear any previous errors
    });

    final result = await SupabaseGoogleSignInService.signInWithGoogle();

    if (mounted) {
      setState(() {
        _isGoogleLoading = false;
      });

      if (result.success) {
        // Show success message and navigate
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Try to load existing onboarding data first
        try {
          await DataManager.instance.ensureInitialized();
          final onboardingProgressResult = await DataManager.instance.onboardingStore.getProgress('user_1');
          
          // Only populate from profile if onboarding data doesn't exist or is empty
          if (onboardingProgressResult.data == null || onboardingProgressResult.data!.steps.isEmpty) {
            final userProfileService = UserProfileService();
            final profile = await userProfileService.getLocalProfile();
            if (profile != null) {
              // User has an existing profile but no onboarding data, populate onboarding with their data
              await OnboardingDataService().populateOnboardingFromProfile(profile);
            }
          } else {
            print('✓ Existing onboarding data found, keeping it');
          }
        } catch (e) {
          print('Could not load onboarding data: $e');
          // Try to populate from profile as fallback
          try {
            final userProfileService = UserProfileService();
            final profile = await userProfileService.getLocalProfile();
            if (profile != null) {
              await OnboardingDataService().populateOnboardingFromProfile(profile);
            }
          } catch (e2) {
            print('Could not load profile for onboarding population: $e2');
          }
        }

        if (mounted) {
          context.go(AppRoutes.onboardingStep1);
        }
      } else {
        // Handle different error types
        if (result.message == 'cancelled') {
          // User cancelled - don't show error, just log
          print('Google sign-in cancelled by user');
        } else {
          // Show actual error
          setState(() {
            _loginError = result.message;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.arrow_back_ios,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                // Login error display
                if (_loginError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.error.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _loginError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Title
                Text(
                  'Welcome back!',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Sign in to your account to continue',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 32),

                // Email Field
                LabeledTextField(
                  label: 'Email Address',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  errorText: _emailError,
                  onChanged: (_) => _validateFields(),
                ),

                const SizedBox(height: 20),

                // Password Field
                LabeledTextField(
                  label: 'Password',
                  controller: _passwordController,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  errorText: _passwordError,
                  onChanged: (_) => _validateFields(),
                  onFieldSubmitted: (_) => _signIn(),
                ),

                const SizedBox(height: 16),

                // Forgot Password
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _forgotPassword,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Forgot Password?',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Sign In Button
                PrimaryButton(
                  text: 'Sign In',
                  onPressed: _isFormValid ? _signIn : null,
                  isLoading: _isLoading,
                  type: ButtonType.filled,
                ),

                const SizedBox(height: 16),

                // Divider
                Row(
                  children: [
                    Expanded(child: Divider(color: theme.dividerColor)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'or',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: theme.dividerColor)),
                  ],
                ),

                const SizedBox(height: 16),

                // Google Sign In Button
                PrimaryButton(
                  text: 'Sign in with Google',
                  onPressed: _signInWithGoogle,
                  isLoading: _isGoogleLoading,
                  type: ButtonType.outlined,
                ),

                const SizedBox(height: 32),

                // Create Account Link
                Center(
                  child: TextButton(
                    onPressed: () {
                      context.go(AppRoutes.register);
                    },
                    child: Text.rich(
                      TextSpan(
                        text: "Don't have an account? ",
                        style: theme.textTheme.bodyMedium,
                        children: [
                          TextSpan(
                            text: 'Create an account',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Helper text
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Demo Credentials',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'For testing purposes, you can use any email and password combination, or sign up for a new account.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
