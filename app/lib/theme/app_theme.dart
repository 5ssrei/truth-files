import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

class AppTheme {
  static ThemeData build() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.red, brightness: Brightness.dark).copyWith(
      primary: AppColors.red,
      onPrimary: AppColors.paper,
      secondary: AppColors.gold,
      onSecondary: AppColors.ink,
      surface: AppColors.desk1,
      onSurface: AppColors.paper,
      error: AppColors.stamp,
    );
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.desk0,
      textTheme: AppFonts.textTheme(base.textTheme).apply(
        bodyColor: AppColors.paper,
        displayColor: AppColors.paper,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.desk0,
        foregroundColor: AppColors.gold,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppFonts.typewriter(const TextStyle(fontSize: 20, color: AppColors.gold)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.paper,
        contentTextStyle: AppFonts.serif(const TextStyle(color: AppColors.ink)),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.gold),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
