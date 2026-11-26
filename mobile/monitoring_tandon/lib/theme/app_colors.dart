import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const lightAccent = Color(0xFF006D77);
  static const darkAccent = Color(0xFF6CCBD0);
  static const darkOnAccent = Color(0xFF082326);
  static const lightBrandStart = Color(0xFF087E87);
  static const lightBrandEnd = Color(0xFF064B58);
  static const darkBrandStart = Color(0xFF174E54);
  static const darkBrandEnd = Color(0xFF102E35);

  static const lightBackground = Color(0xFFF4F7F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceAlt = Color(0xFFEAF1F1);
  static const lightBorder = Color(0xFFD4DFDF);
  static const lightTextSecondary = Color(0xFF526466);
  static const lightSuccess = Color(0xFF216B45);
  static const lightWarning = Color(0xFF805400);
  static const lightDanger = Color(0xFFB42318);

  static const darkBackground = Color(0xFF0B1213);
  static const darkSurface = Color(0xFF121C1D);
  static const darkSurfaceAlt = Color(0xFF1B292A);
  static const darkBorder = Color(0xFF38494A);
  static const darkTextSecondary = Color(0xFFB3C1C1);
  static const darkSuccess = Color(0xFF75D39A);
  static const darkWarning = Color(0xFFF2C14E);
  static const darkDanger = Color(0xFFFF8585);
}

@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.surfaceAlt,
    required this.border,
    required this.textSecondary,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color surfaceAlt;
  final Color border;
  final Color textSecondary;
  final Color success;
  final Color warning;
  final Color danger;

  static const light = AppThemeColors(
    surfaceAlt: AppColors.lightSurfaceAlt,
    border: AppColors.lightBorder,
    textSecondary: AppColors.lightTextSecondary,
    success: AppColors.lightSuccess,
    warning: AppColors.lightWarning,
    danger: AppColors.lightDanger,
  );

  static const dark = AppThemeColors(
    surfaceAlt: AppColors.darkSurfaceAlt,
    border: AppColors.darkBorder,
    textSecondary: AppColors.darkTextSecondary,
    success: AppColors.darkSuccess,
    warning: AppColors.darkWarning,
    danger: AppColors.darkDanger,
  );

  @override
  AppThemeColors copyWith({
    Color? surfaceAlt,
    Color? border,
    Color? textSecondary,
    Color? success,
    Color? warning,
    Color? danger,
  }) {
    return AppThemeColors(
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textSecondary: textSecondary ?? this.textSecondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}
