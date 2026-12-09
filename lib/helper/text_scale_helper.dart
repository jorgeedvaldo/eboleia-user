import 'package:flutter/widgets.dart';

extension TextScaleSizing on BuildContext {
  /// A fixed [height] designed for 100% text, plus the extra room that [textHeight] worth of text
  /// needs at the user's text size, so boxes holding text do not overflow when the system font
  /// size is larger.
  double textScaledHeight(double height, {required double textHeight}) {
    final TextScaler textScaler = MediaQuery.textScalerOf(this);
    return height + textScaler.scale(textHeight) - textHeight;
  }
}
