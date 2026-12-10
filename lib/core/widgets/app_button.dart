import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';

enum AppButtonVariant {
  /// Yellow background, black text — the main action of a screen.
  primary,
  /// Black background, white text.
  secondary,
  /// Transparent background, black outline.
  outline,
  /// Text only.
  text,
}

/// eBoleia button. Disabled when [onPressed] is null; shows a spinner while [isLoading].
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final Widget? leading;
  final double? width;
  final double height;
  final double radius;
  final double? fontSize;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry margin;
  final FontWeight fontWeight;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.leading,
    this.width,
    this.height = AppSpacing.buttonHeight,
    this.radius = AppRadius.button,
    this.fontSize,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderWidth = 1.2,
    this.margin = EdgeInsets.zero,
    this.fontWeight = AppTypography.semiBold,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool enabled = onPressed != null && !isLoading;
    final Color onSurface = isDark ? Colors.white : AppColors.secondary;

    Color bg; Color fg; BorderSide side = BorderSide.none;
    switch (variant) {
      case AppButtonVariant.primary:
        bg = AppColors.primary; fg = AppColors.secondary;
      case AppButtonVariant.secondary:
        bg = isDark ? Colors.white : AppColors.secondary; fg = isDark ? AppColors.secondary : Colors.white;
      case AppButtonVariant.outline:
        bg = Colors.transparent; fg = onSurface; side = BorderSide(color: borderColor ?? onSurface, width: borderWidth);
      case AppButtonVariant.text:
        bg = Colors.transparent; fg = onSurface;
    }
    bg = backgroundColor ?? bg;
    fg = foregroundColor ?? fg;
    if (onPressed == null) {
      // Disabled: grey with readable text (loading keeps the variant colours).
      if (variant == AppButtonVariant.primary || variant == AppButtonVariant.secondary) { bg = AppColors.disabled; fg = AppColors.onDisabled; }
      else { fg = AppColors.onDisabled; side = side == BorderSide.none ? side : const BorderSide(color: AppColors.disabled); }
    } else if (borderColor != null && side == BorderSide.none) {
      side = BorderSide(color: borderColor!, width: borderWidth);
    }

    final TextStyle style = TextStyle(fontFamily: AppTypography.fontFamily, fontWeight: fontWeight, fontSize: fontSize ?? 15, color: fg, height: 1.2);

    return Padding(
      padding: margin,
      child: SizedBox(
        width: width ?? double.infinity,
        height: height < AppSpacing.minTapTarget ? AppSpacing.minTapTarget : height,
        child: TextButton(
          onPressed: enabled ? onPressed : (isLoading ? () {} : null),
          style: TextButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: bg,
            disabledForegroundColor: fg,
            overlayColor: fg,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: side),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: isLoading
                ? SizedBox(key: const ValueKey('loading'), height: 22, width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: fg, semanticsLabel: label))
                : Row(key: const ValueKey('label'), mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                    if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.xs)]
                    else if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: AppSpacing.xs)],
                    Flexible(child: Text(label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center)),
                  ]),
          ),
        ),
      ),
    );
  }
}
