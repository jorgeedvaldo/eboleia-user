import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';

/// eBoleia card: white surface, 16 radius, discreet border (no heavy shadow).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final bool selected;
  final double radius;

  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpacing.md), this.margin,
    this.onTap, this.color, this.selected = false, this.radius = AppRadius.card});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BorderRadius br = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? theme.cardColor,
        borderRadius: br,
        border: Border.all(color: selected ? theme.primaryColor : theme.dividerColor, width: selected ? 1.6 : 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(onTap: onTap, borderRadius: br, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}
