import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
class ButtonWidget extends StatelessWidget {
  final Function()? onPressed;
  final String buttonText;
  final bool transparent;
  final EdgeInsets margin;
  final double height;
  final double width;
  final double? fontSize;
  final double radius;
  final IconData? icon;
  final String? imageIcon;
  final bool showBorder;
  final double borderWidth;
  final Color? borderColor;
  final Color? textColor;
  final Color? backgroundColor;
  final bool boldText;

  static const double minTapHeight = 48;

  const ButtonWidget({
    super.key, this.onPressed,
    required this.buttonText,
    this.transparent = false,
    this.margin = EdgeInsets.zero,
    this.width = Dimensions.webMaxWidth, this.height = AppSpacing.buttonHeight,
    this.fontSize,
    this.radius = AppRadius.button,
    this.icon,
    this.imageIcon,
    this.showBorder = false,
    this.borderWidth=1,
    this.borderColor,
    this.textColor,
    this.backgroundColor,
    this.boldText = true
  });

  @override
  Widget build(BuildContext context) {
    // eBoleia: yellow with black text; transparent variants use the accent text colour; disabled is grey.
    final Color foreground = onPressed == null && backgroundColor == null
        ? AppColors.onDisabled
        : textColor ?? (transparent ? Theme.of(context).accentTextColor : AppColors.secondary);
    final ButtonStyle flatButtonStyle = TextButton.styleFrom(
      backgroundColor:
      backgroundColor ?? (onPressed == null ? (transparent ? Colors.transparent : AppColors.disabled) : transparent ? Colors.transparent : Theme.of(context).primaryColor),
      // Never shorter than the 48 dp Material minimum tap target.
      minimumSize: Size(width, math.max(height, minTapHeight)),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        // Filled buttons are flat: a border only for outline (transparent) buttons or an explicit colour.
        side: showBorder && (transparent || borderColor != null) ?
        BorderSide(color: borderColor ?? Theme.of(context).accentTextColor, width: borderWidth) :
        const BorderSide(color: Colors.transparent),
      ),
    );


    return Center(child: SizedBox(
      width: width,
      child: Padding(padding: margin,
        child: TextButton(
          onPressed: onPressed,
          style: flatButtonStyle,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            icon != null ?
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeExtraSmall),
              child: Icon(icon, size: 20, color: foreground),
            ) :
            imageIcon != null ?
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeExtraSmall),
              child: AppImage(imageIcon!, height: 20, width: 20),
            ) :
            const SizedBox(),

            Flexible(
              child: Text(
                buttonText, textAlign: TextAlign.center,
                style: boldText ?
                textSemiBold.copyWith(
                  color: foreground,
                  fontSize: fontSize ?? Dimensions.fontSizeDefault,
                  overflow: TextOverflow.ellipsis,
                ) :
                textRegular.copyWith(
                  color: foreground,
                  fontSize: fontSize ?? Dimensions.fontSizeDefault,
                ),
              ),
            ),
          ]),
        ),
      ),
    ));
  }
}