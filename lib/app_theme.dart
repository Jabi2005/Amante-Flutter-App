import 'package:flutter/material.dart';

/// Global theme notifier. Kept in a separate file to avoid circular imports.
class AppTheme {
  AppTheme._();
  static final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier(ThemeMode.dark);

  // New Amethyst & Rose Pink Theme Constants
  static const Color accent = Color(0xFFE040FB); // Vibrant Pink/Purple
  static const Color accentDark = Color(0xFF7C4DFF); // Deep Purple
  static const Color backgroundLight = Color(0xFFF9F6FC);
  static const Color backgroundDark = Color(0xFF120E1F);
  static const Color surfaceLight = Colors.white;
  static const Color surfaceDark = Color(0xFF1E1835);
}
