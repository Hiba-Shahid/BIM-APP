import 'package:flutter/material.dart';

class AppColors {
  
  // Primary palette - Matching Figma sage green theme
  static const Color primary = Color(0xFF5DB075); // Main green from Figma
  static const Color primaryDark = Color(0xFF4A9D63); // Darker shade
  static const Color secondary = Color(0xFF92CDA8); // Light green
  static const Color tertiary = Color(0xFFFF9966); // Orange accent
  
  // Figma-inspired feature colors for cards
  static const Color cardGreen = Color(0xFF5DB075); // Steps/activity card
  static const Color cardDarkBlue = Color(0xFF5C6BC0); // Heart rate card
  static const Color cardBlue = Color(0xFF7986CB); // Light blue variant
  static const Color cardOrange = Color(0xFFFFB74D); // Calorie card
  static const Color cardLightOrange = Color(0xFFFFA726); // Light orange
  static const Color cardCyan = Color(0xFF4DD0E1); // Water/hydration card
  static const Color cardTurquoise = Color(0xFF26C6DA); // Turquoise variant
  
  // Background colors - Sage green from Figma
  static const Color background = Color(0xFFB8CFC5); // Main sage background from Figma
  static const Color backgroundLight = Color(0xFFD4E5DE); // Lighter sage
  static const Color surface = Color(0xFFFFFFFF); // White cards/surfaces
  static const Color surfaceVariant = Color(0xFFF5FAF7); // Off-white
  
  // Text colors
  static const Color textPrimary = Color(0xFF2C5446); // Dark green for main text
  static const Color textSecondary = Color(0xFF5A7469); // Medium green for secondary text
  static const Color textDisabled = Color(0xFFB8D4C5); // Muted for disabled
  static const Color textHelper = Color(0xFF8FA99C); // Helper text
  static const Color textDark = Color(0xFF1F3D33); // Very dark for emphasis
  static const Color textOnCard = Color(0xFFFFFFFF); // White text on colored cards
  static const Color textLight = Color(0xFFFFFFFF); // White text
  
  // Surface colors
  static const Color onSurface = Color(0xFF1F3D33);
  static const Color onSurfaceVariant = Color(0xFF5A7469);
  
  // Extended colors
  static const Color primaryLight = Color(0xFF7EC896);
  static const Color secondaryLight = Color(0xFFB5DEC5);
  static const Color secondaryDark = Color(0xFF6FA887);
  
  // State colors
  static const Color error = Color(0xFFFF6B6B);
  static const Color success = Color(0xFF5DB075);
  static const Color warning = Color(0xFFFFD93D);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFE4E4);
  static const Color onErrorContainer = Color(0xFF8B3A3A);
  
  // Gradient colors - From Figma design
  static const Color gradientStart = Color(0xFF5DB075);
  static const Color gradientMiddle = Color(0xFF6EBE87);
  static const Color gradientEnd = Color(0xFF92CDA8);
  
  // Blue gradient for heart rate cards
  static const Color blueGradientStart = Color(0xFF5C6BC0);
  static const Color blueGradientEnd = Color(0xFF7986CB);
  
  // Orange gradient for calorie/time cards
  static const Color orangeGradientStart = Color(0xFFFFB74D);
  static const Color orangeGradientEnd = Color(0xFFFFA726);
  
  // Cyan gradient for water/hydration cards
  static const Color cyanGradientStart = Color(0xFF4DD0E1);
  static const Color cyanGradientEnd = Color(0xFF26C6DA);
  
  // Accent gradients
  static const Color accentGradientStart = Color(0xFF92CDA8);
  static const Color accentGradientEnd = Color(0xFF5DB075);
  
  // Card colors - White cards with subtle borders
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE8F0EC);
  
  // Shimmer/highlight colors
  static const Color shimmer = Color(0x33FFFFFF);
  static const Color highlight = Color(0xFFFFFFFF);
}