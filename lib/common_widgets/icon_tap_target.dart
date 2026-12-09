import 'package:material_ui/material_ui.dart';

/// An icon-only tap area: keeps the icon at its drawn size but makes the tappable box at least
/// [minSize] (48 dp, the Material minimum) and gives screen readers a label and a long-press
/// tooltip, which a bare InkWell/GestureDetector around an icon lacks.
class IconTapTarget extends StatelessWidget {
  /// Already translated, e.g. `'close'.tr`.
  final String semanticLabel;
  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius? borderRadius;
  final double minSize;
  final bool showTooltip;

  const IconTapTarget({
    super.key,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
    this.borderRadius,
    this.minSize = 48,
    this.showTooltip = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget target = InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    );

    if(showTooltip && semanticLabel.isNotEmpty) {
      target = Tooltip(message: semanticLabel, excludeFromSemantics: true, child: target);
    }

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: target,
    );
  }
}
