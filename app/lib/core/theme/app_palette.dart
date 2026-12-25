import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Contextual neutrals. Brand, artwork and game-table colours stay unchanged.
class AppPalette {
  const AppPalette(this.light);
  final bool light;
  static AppPalette of(BuildContext context) =>
      AppPalette(Theme.of(context).brightness == Brightness.light);
  Color get bg => light ? AppColors.lightBg : AppColors.bg;
  Color get bgElevated => light ? Colors.white : AppColors.bgElevated;
  Color get surface => light ? Colors.white : AppColors.surface;
  Color get surfaceAlt =>
      light ? AppColors.lightSurfaceAlt : AppColors.surfaceAlt;
  Color get surfaceHigh =>
      light ? AppColors.lightSurfaceHigh : AppColors.surfaceHigh;
  Color get inputFill =>
      light ? AppColors.lightSurfaceHigh : AppColors.inputFill;
  Color get divider => light ? AppColors.lightDivider : AppColors.divider;
  Color get line => light ? AppColors.lightLine : AppColors.line;
  Color get textPrimary =>
      light ? AppColors.lightTextPrimary : AppColors.textPrimary;
  Color get textSecondary =>
      light ? AppColors.lightTextSecondary : AppColors.textSecondary;
  Color get textTertiary =>
      light ? AppColors.lightTextSecondary : AppColors.textTertiary;
}
