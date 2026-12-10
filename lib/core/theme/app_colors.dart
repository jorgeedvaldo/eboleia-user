import 'package:material_ui/material_ui.dart';

/// eBoleia design system — official palette.
///
/// Every colour in the app comes from here (through [AppTheme]); screens read them from the
/// theme (`Theme.of(context)`), never as literals, so a brand change happens in one place.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFFFFC300);      // Amarelo — actions, selection, highlights
  static const Color secondary = Color(0xFF111111);    // Preto — text, icons, contrast
  static const Color neutral1 = Color(0xFFF5F5F5);     // Cinzento-claro — secondary background
  static const Color neutral2 = Color(0xFFFFFFFF);     // Branco — main background

  // Status
  static const Color success = Color(0xFF28A745);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFE53935);
  static const Color info = Color(0xFF2196F3);

  // Derived tones (only for states of the colours above)
  static const Color primaryPressed = Color(0xFFE6B000);
  static const Color primarySoft = Color(0xFFFFF3CC);  // selected chips, soft highlights
  static const Color textPrimary = secondary;
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color textHint = Color(0xFF9E9E9E);
  static const Color border = Color(0xFFE3E3E3);
  static const Color disabled = Color(0xFFD6D6D6);
  static const Color onDisabled = Color(0xFF6E6E6E);

  // Dark theme surfaces
  static const Color darkBackground = Color(0xFF111111);
  static const Color darkSurface = Color(0xFF1C1C1C);
  static const Color darkSurfaceHigh = Color(0xFF262626);
  static const Color darkBorder = Color(0xFF333333);
  static const Color darkTextSecondary = Color(0xFFB3B3B3);
}
