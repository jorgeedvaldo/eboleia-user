import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A short label (category names) that wraps only between words. If its longest word does
/// not fit the available width on one line, the font shrinks just enough for that word to
/// fit (down to [minFontScale] of [style]'s size) instead of breaking it ('Schedul' / 'ed').
class WordWrapLabel extends StatelessWidget {
  final String text;
  final TextStyle style;
  final int maxLines;
  final TextAlign textAlign;
  final double minFontScale;

  const WordWrapLabel(this.text, {
    super.key, required this.style, this.maxLines = 2, this.textAlign = TextAlign.center, this.minFontScale = 0.6,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      TextStyle fitted = style;
      if (constraints.hasBoundedWidth && text.isNotEmpty) {
        final TextScaler textScaler = MediaQuery.textScalerOf(context);
        final TextDirection direction = Directionality.of(context);
        double widest = 0;
        for (final String word in text.split(RegExp(r'\s+'))) {
          if (word.isEmpty) continue;
          final TextPainter painter = TextPainter(
            text: TextSpan(text: word, style: DefaultTextStyle.of(context).style.merge(style)),
            textDirection: direction, textScaler: textScaler, maxLines: 1,
          )..layout();
          widest = math.max(widest, painter.width);
          painter.dispose();
        }
        if (widest > constraints.maxWidth && style.fontSize != null) {
          // Slightly under the exact ratio so rounding never re-triggers the break.
          final double scale = math.max(minFontScale, (constraints.maxWidth / widest) * 0.98);
          fitted = style.copyWith(fontSize: style.fontSize! * scale);
        }
      }
      return Text(text, style: fitted, maxLines: maxLines, overflow: TextOverflow.ellipsis, textAlign: textAlign);
    });
  }
}
