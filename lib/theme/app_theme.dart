import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.background,
      surfaceContainerHighest: AppColors.surfaceVariant,
      onSurface: AppColors.onSurface,
      onSurfaceVariant: AppColors.onSurfaceVariant,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Use default Material fonts to avoid network requests

      // Text theme
      textTheme: TextTheme(
        displayLarge:
            AppTypography.displayLarge.copyWith(color: AppColors.textPrimary),
        displayMedium:
            AppTypography.displayMedium.copyWith(color: AppColors.textPrimary),
        displaySmall:
            AppTypography.displaySmall.copyWith(color: AppColors.textPrimary),
        headlineLarge:
            AppTypography.headlineLarge.copyWith(color: AppColors.textPrimary),
        headlineMedium:
            AppTypography.headlineMedium.copyWith(color: AppColors.textPrimary),
        headlineSmall:
            AppTypography.headlineSmall.copyWith(color: AppColors.textPrimary),
        titleLarge:
            AppTypography.titleLarge.copyWith(color: AppColors.textPrimary),
        titleMedium:
            AppTypography.titleMedium.copyWith(color: AppColors.textPrimary),
        titleSmall:
            AppTypography.titleSmall.copyWith(color: AppColors.textSecondary),
        bodyLarge:
            AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
        bodyMedium:
            AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        bodySmall:
            AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        labelLarge:
            AppTypography.labelLarge.copyWith(color: AppColors.textPrimary),
        labelMedium:
            AppTypography.labelMedium.copyWith(color: AppColors.textSecondary),
        labelSmall:
            AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
      ),

      // AppBar theme
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: AppColors.surface,
        titleTextStyle:
            AppTypography.titleLarge.copyWith(color: AppColors.textPrimary),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),

      // Card theme - Enhanced with subtle shadows
      cardTheme: CardThemeData(
        elevation: 3,
        shadowColor: Colors.black.withOpacity(0.08),
        surfaceTintColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      // Elevated button theme - Primary filled teal
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: AppColors.primary.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          minimumSize: const Size(double.infinity, 56),
          textStyle: AppTypography.labelLarge,
        ),
      ),

      // Filled button theme - Secondary tonal coral
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.secondary.withOpacity(0.12),
          foregroundColor: AppColors.secondary,
          elevation: 2,
          shadowColor: AppColors.secondary.withOpacity(0.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          minimumSize: const Size(double.infinity, 56),
          textStyle: AppTypography.labelLarge,
        ),
      ),

      // Outlined button theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          minimumSize: const Size(double.infinity, 56),
          textStyle: AppTypography.labelLarge,
        ),
      ),

      // Text button theme - Gray with ripple effect
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textHelper,
          overlayColor: AppColors.primary.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: AppTypography.labelLarge,
        ),
      ),

      // Input decoration theme - Enhanced with better shadows
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: AppColors.onSurfaceVariant.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: AppColors.onSurfaceVariant.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle:
            AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        helperStyle:
            AppTypography.bodySmall.copyWith(color: AppColors.textHelper),
        errorStyle: AppTypography.bodySmall.copyWith(color: AppColors.error),
      ),

      // Bottom navigation bar theme - White background with thin divider
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textHelper,
        elevation: 8,
        selectedLabelStyle:
            AppTypography.bodySmall.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppTypography.bodySmall,
      ),

      // Checkbox theme
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),

      // Slider theme - Teal progress, coral indicators
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.background,
        thumbColor: AppColors.secondary,
        overlayColor: AppColors.secondary.withOpacity(0.2),
        trackHeight: 6,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
      ),
    );
  }

  static ThemeData darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.primaryLight,
      secondary: AppColors.secondaryLight,
      surface: AppColors.backgroundDark,
      onSurface: AppColors.onSurfaceDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Use default Material fonts to avoid network requests

      // Text theme for dark mode
      textTheme: TextTheme(
        displayLarge:
            AppTypography.displayLarge.copyWith(color: AppColors.onSurfaceDark),
        displayMedium: AppTypography.displayMedium
            .copyWith(color: AppColors.onSurfaceDark),
        displaySmall:
            AppTypography.displaySmall.copyWith(color: AppColors.onSurfaceDark),
        headlineLarge: AppTypography.headlineLarge
            .copyWith(color: AppColors.onSurfaceDark),
        headlineMedium: AppTypography.headlineMedium
            .copyWith(color: AppColors.onSurfaceDark),
        headlineSmall: AppTypography.headlineSmall
            .copyWith(color: AppColors.onSurfaceDark),
        titleLarge:
            AppTypography.titleLarge.copyWith(color: AppColors.onSurfaceDark),
        titleMedium:
            AppTypography.titleMedium.copyWith(color: AppColors.onSurfaceDark),
        titleSmall: AppTypography.titleSmall
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
        bodyLarge: AppTypography.bodyLarge
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
        bodyMedium: AppTypography.bodyMedium
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
        bodySmall: AppTypography.bodySmall
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
        labelLarge:
            AppTypography.labelLarge.copyWith(color: AppColors.onSurfaceDark),
        labelMedium: AppTypography.labelMedium
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
        labelSmall: AppTypography.labelSmall
            .copyWith(color: AppColors.onSurfaceDark.withOpacity(0.8)),
      ),

      // AppBar theme for dark mode
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: AppColors.surfaceDark,
        titleTextStyle:
            AppTypography.titleLarge.copyWith(color: AppColors.onSurfaceDark),
        iconTheme: const IconThemeData(color: AppColors.onSurfaceDark),
      ),

      // Card theme for dark mode
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.3),
        surfaceTintColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // Continue with similar dark theme adaptations...
    );
  }
}
