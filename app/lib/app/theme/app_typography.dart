import 'package:bookia_mobile/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Type scale of BookiaWeb: Literata for titles, Source Sans 3 for UI text.
/// The fonts are bundled assets (SIL OFL 1.1), not package dependencies.
abstract final class AppTypography {
  static const _serifFallback = ['Georgia', 'Noto Serif', 'serif'];

  static TextTheme textTheme() {
    TextStyle title(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.serif,
      fontFamilyFallback: _serifFallback,
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      letterSpacing: -0.2,
      color: AppColors.textPrimary,
    );
    TextStyle body(double size, FontWeight weight, Color color) => TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: size,
      fontWeight: weight,
      color: color,
    );

    return TextTheme(
      displaySmall: title(32, FontWeight.w600),
      headlineMedium: title(28, FontWeight.w600),
      headlineSmall: title(24, FontWeight.w600),
      titleLarge: title(20, FontWeight.w600),
      titleMedium: body(17, FontWeight.w600, AppColors.textPrimary),
      titleSmall: body(15, FontWeight.w600, AppColors.textPrimary),
      bodyLarge: body(16, FontWeight.w400, AppColors.textPrimary),
      // One step bigger than Material, like the web's 16-18 px body text.
      bodyMedium: body(15, FontWeight.w400, AppColors.textSecondary),
      bodySmall: body(13, FontWeight.w400, AppColors.textSecondary),
      labelLarge: body(15, FontWeight.w600, AppColors.primary),
      labelMedium: body(13, FontWeight.w500, AppColors.textPrimary),
      labelSmall: body(12, FontWeight.w600, AppColors.primary),
    );
  }
}
