import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colors from the design canvas: dark surfaces, coral accent.
class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF0B0B0F);
  static const Color nav = Color(0xFF16161C);
  static const Color surface = Color(0xFF16161C);
  static const Color surface2 = Color(0xFF1F1F27);
  static const Color line = Color(0xFF25252E);
  static const Color lineStrong = Color(0xFF34343F);
  static const Color text = Color(0xFFF3F4F6);
  static const Color textSoft = Color(0xFFA1A6B0);
  static const Color textFaint = Color(0xFF8B909A);
  static const Color textDim = Color(0xFF5C616B);

  /// Coral for text, icons, borders and progress on the dark background.
  static const Color accent = Color(0xFFFF6B81);

  /// Deeper coral for filled buttons and chips: white text on it passes 4.5:1.
  static const Color accentFill = Color(0xFFE0144A);
  static const Color accentFillEnd = Color(0xFFD6401C);
  static const Color onAccent = Color(0xFFFFFFFF);

  /// Dark text on light fills (white chips, the light Close button).
  static const Color ink = Color(0xFF0B0B0F);

  /// Second stat color (sets), and the bright ends of the rings and bars.
  static const Color accent2 = Color(0xFFFF9A5C);
  static const Color glowStart = Color(0xFFFF3B6B);
  static const Color glowEnd = Color(0xFFFF7A4D);
  static const Color glowEnd2 = Color(0xFFFFB15C);

  /// Muscle still recovering (dim, so it differs from coral in lightness too).
  static const Color recovering = Color(0xFF6B5A4E);

  static const Color streak = Color(0xFFFF8A4C);
  static const Color warnBg = Color(0xFF3A2A1E);
  static const Color warnText = Color(0xFFFFB48A);
  static const Color scrim = Color(0xCC060708);

  /// Filled buttons, the Spin button, selected chips.
  static const LinearGradient fillGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentFill, accentFillEnd],
  );

  /// Bars and rings (graphics only, no text on top).
  static const LinearGradient glowGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [glowStart, glowEnd],
  );

  static const List<BoxShadow> glow = [
    BoxShadow(color: Color(0x59FF4060), blurRadius: 28, offset: Offset(0, 10)),
  ];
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
    primary: AppColors.accentFill,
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
      // Same bar style as main.dart, so an AppBar doesn't repaint the
      // system navigation bar black.
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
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
