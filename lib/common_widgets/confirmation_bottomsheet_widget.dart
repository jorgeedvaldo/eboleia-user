import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class ConfirmationBottomsheetWidget extends StatelessWidget {
  final String icon;
  final String? title;
  final String? description;
  final Function onYesPressed;
  final bool isLogOut;
  final Function? onNoPressed;
  final bool isLoading;
  final Color? iconColor;
  const ConfirmationBottomsheetWidget({
    super.key, required this.icon, this.title, this.description, required this.onYesPressed,
    required this.onNoPressed, this.isLogOut = false, this.isLoading = false, this.iconColor
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: Get.width,
      decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: AppRadius.sheetRadius
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: Dimensions.paddingSizeSmall),
        Container(height: 4, width: 40, decoration: BoxDecoration(
          color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2),
        )),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        Container(
          height: 64, width: 64,
          padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
          decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error,
              borderRadius: BorderRadius.circular(50)
          ),
          child: AppImage(icon, color: iconColor),
        ),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        if(title != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
            child: Text(
              title ?? '', textAlign: TextAlign.center,
              style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),
          ) ,

        if(description != null)
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge).copyWith(top: Dimensions.paddingSizeSmall),
            child: Text(description ?? '', style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodySmall?.color), textAlign: TextAlign.center),
          ),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge).copyWith(bottom: Dimensions.paddingSizeLarge),
          child: isLoading ?
          const Center(child: AppLoader()) :
          Row(children: [
            Expanded(child: ButtonWidget(
              buttonText: isLogOut ? 'yes'.tr : 'no'.tr,
              transparent: true, showBorder: true,
              onPressed: () => isLogOut ? onYesPressed() : onNoPressed != null ? onNoPressed!() : Get.back(),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(child: ButtonWidget(
              buttonText: isLogOut ? 'no'.tr : 'yes'.tr,
              onPressed: () => isLogOut ? Get.back() : onYesPressed(),
            )),
          ]),
        )),
      ]),
    );
  }
}
