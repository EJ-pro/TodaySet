import 'package:flutter/material.dart';

/// Colors from the design canvas (docs/01 Product/디자인 벤치마킹.md).
class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF0E0F12);
  static const Color nav = Color(0xFF121317);
  static const Color surface = Color(0xFF181A1F);
  static const Color surface2 = Color(0xFF23262D);
  static const Color line = Color(0xFF2E3138);
  static const Color lineStrong = Color(0xFF3A3E46);
  static const Color text = Color(0xFFF3F4F6);
  static const Color textSoft = Color(0xFFA1A6B0);
  static const Color textFaint = Color(0xFF8B909A);
  static const Color textDim = Color(0xFF5C616B);
  static const Color accent = Color(0xFFD4FF3A);
  static const Color onAccent = Color(0xFF0E0F12);
  static const Color streak = Color(0xFFFF8A4C);
  static const Color warnBg = Color(0xFF3A2A1E);
  static const Color warnText = Color(0xFFFFB48A);
  static const Color scrim = Color(0xCC060708);
}

/// Text styles. Both fonts are variable fonts, so the weight is also set
/// as a 'wght' variation (FontWeight alone does not move the axis).
class AppText {
  AppText._();

  static TextStyle grotesk(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.text,
    double letterSpacing = -0.5,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'SpaceGrotesk',
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle inter(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.text,
    double letterSpacing = 0,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Small caps-style label, e.g. "TODAY'S COMMON DRAW".
  static TextStyle eyebrow({Color color = AppColors.accent}) =>
      inter(11, weight: FontWeight.w700, color: color, letterSpacing: 1);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.onAccent,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    surface: AppColors.bg,
    onSurface: AppColors.text,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'Inter',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surface2,
      contentTextStyle: AppText.inter(14),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.accent,
    ),
  );
}
