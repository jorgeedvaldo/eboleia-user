import 'package:material_ui/material_ui.dart';

/// eBoleia corner radii.
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double button = 12;
  static const double field = 12;
  static const double card = 16;
  static const double sheet = 24;
  static const double pill = 999;

  static const BorderRadius buttonRadius = BorderRadius.all(Radius.circular(button));
  static const BorderRadius fieldRadius = BorderRadius.all(Radius.circular(field));
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius sheetRadius = BorderRadius.vertical(top: Radius.circular(sheet));
}
