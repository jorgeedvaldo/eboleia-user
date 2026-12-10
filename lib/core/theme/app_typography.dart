import 'package:material_ui/material_ui.dart';

/// eBoleia typography — Montserrat.
///
/// Bold (700) titles and highlights · SemiBold (600) subtitles and buttons ·
/// Medium (500) main information · Regular (400) body text and descriptions.
abstract final class AppTypography {
  static const String fontFamily = 'Montserrat';

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  static TextTheme textTheme(Color primaryText, Color secondaryText) => TextTheme(
    displaySmall: TextStyle(fontFamily: fontFamily, fontWeight: bold, fontSize: 32, height: 1.2, color: primaryText),
    headlineMedium: TextStyle(fontFamily: fontFamily, fontWeight: bold, fontSize: 24, height: 1.25, color: primaryText),
    headlineSmall: TextStyle(fontFamily: fontFamily, fontWeight: bold, fontSize: 20, height: 1.3, color: primaryText),
    titleLarge: TextStyle(fontFamily: fontFamily, fontWeight: bold, fontSize: 18, height: 1.3, color: primaryText),
    titleMedium: TextStyle(fontFamily: fontFamily, fontWeight: semiBold, fontSize: 16, height: 1.35, color: primaryText),
    titleSmall: TextStyle(fontFamily: fontFamily, fontWeight: semiBold, fontSize: 14, height: 1.35, color: primaryText),
    bodyLarge: TextStyle(fontFamily: fontFamily, fontWeight: medium, fontSize: 16, height: 1.45, color: primaryText),
    bodyMedium: TextStyle(fontFamily: fontFamily, fontWeight: regular, fontSize: 14, height: 1.45, color: primaryText),
    bodySmall: TextStyle(fontFamily: fontFamily, fontWeight: regular, fontSize: 12, height: 1.4, color: secondaryText),
    labelLarge: TextStyle(fontFamily: fontFamily, fontWeight: semiBold, fontSize: 15, height: 1.2, color: primaryText),
    labelMedium: TextStyle(fontFamily: fontFamily, fontWeight: medium, fontSize: 12, height: 1.2, color: primaryText),
    labelSmall: TextStyle(fontFamily: fontFamily, fontWeight: medium, fontSize: 11, height: 1.2, color: secondaryText),
  );
}
