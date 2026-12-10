import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';

class AppBottomNavigationItem {
  final String label;
  final IconData? icon;
  final IconData? activeIcon;
  /// eBoleia SVG icon (assets/icons); tinted black when active, grey otherwise. Used instead of [icon].
  final String? asset;
  const AppBottomNavigationItem({required this.label, this.icon, this.activeIcon, this.asset})
      : assert(asset != null || icon != null);
}

/// eBoleia bottom navigation: flat white bar; the active item is a yellow pill with black icon and label.
class AppBottomNavigation extends StatelessWidget {
  final List<AppBottomNavigationItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  static const double height = 64;

  const AppBottomNavigation({super.key, required this.items, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: theme.dividerColor),
        boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(children: List.generate(items.length, (i) {
        final bool selected = i == currentIndex;
        final AppBottomNavigationItem item = items[i];
        final Color inactive = isDark ? Colors.white70 : AppColors.textSecondary;
        return Expanded(child: Semantics(
          selected: selected, button: true, label: item.label,
          child: InkWell(
            onTap: () => onTap(i),
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: Center(child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(horizontal: selected ? AppSpacing.sm : AppSpacing.xxs, vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: ExcludeSemantics(child: Column(mainAxisSize: MainAxisSize.min, children: [
                item.asset != null
                    ? AppImage(item.asset!, width: 22, height: 22, color: selected ? AppColors.secondary : inactive)
                    : Icon(selected ? (item.activeIcon ?? item.icon) : item.icon, size: AppSpacing.iconSize, color: selected ? AppColors.secondary : inactive),
                const SizedBox(height: 2),
                FittedBox(fit: BoxFit.scaleDown, child: Text(item.label, maxLines: 1, style: TextStyle(
                  fontFamily: AppTypography.fontFamily, fontSize: 11, height: 1.1,
                  fontWeight: selected ? AppTypography.semiBold : AppTypography.medium,
                  color: selected ? AppColors.secondary : inactive,
                ))),
              ])),
            )),
          ),
        ));
      })),
    );
  }
}
