import 'package:flutter/material.dart';

import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Single source of truth for the app's Material theme.
///
/// Font: the Figma design uses **Poppins**. Add the Poppins TTF files to
/// `assets/fonts/` and un-comment the `fonts:` block in `pubspec.yaml`.
/// Until then Flutter silently falls back to the platform font.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Poppins';

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: ColorsPath.primary,
      primary: ColorsPath.primary,
      secondary: ColorsPath.aquaBlue,
      error: ColorsPath.error,
      surface: ColorsPath.white,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: ColorsPath.background,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: ColorsPath.background,
        foregroundColor: ColorsPath.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ColorsPath.primary
              : Colors.transparent,
        ),
        side: const BorderSide(color: ColorsPath.border, width: 1.5),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ColorsPath.primary,
      ),
      dividerTheme: const DividerThemeData(
        color: ColorsPath.lightBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
