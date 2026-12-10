import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

class CustomIconCard extends StatelessWidget {
  final String icon;
  final Function()? onTap;
  final Color? iconColor;
  final Color? backGroundColor;
  /// Read out by screen readers and shown on long press; already translated.
  final String? semanticLabel;
  const CustomIconCard({
    super.key, required this.icon, this.onTap,
    this.iconColor,this.backGroundColor, this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final Widget card = GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(width: .25, color: Theme.of(context).cardColor),
              borderRadius: BorderRadius.circular(100),
              color: backGroundColor ?? Theme.of(context).cardColor
            ),
            child: Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
              child: SizedBox(
                width: Dimensions.iconSizeLarge,
                child: AppImage(icon, color: iconColor),
              ),
            ),
          ),
        ),
      ]),
    );

    if(semanticLabel == null) {
      return card;
    }
    return Semantics(
      button: true, label: semanticLabel, onTap: onTap, excludeSemantics: true,
      child: Tooltip(message: semanticLabel!, excludeFromSemantics: true, child: card),
    );
  }
}