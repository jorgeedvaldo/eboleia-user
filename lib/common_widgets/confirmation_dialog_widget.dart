import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class ConfirmationDialogWidget extends StatelessWidget {
  final String icon;
  final String? title;
  final String description;
  final Function onYesPressed;
  final bool isLogOut;
  final Function? onNoPressed;
  final bool isLoading;
  const ConfirmationDialogWidget({super.key, required this.icon, this.title, required this.description, required this.onYesPressed,
    this.isLogOut = false, this.onNoPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      surfaceTintColor: Colors.transparent,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      insetPadding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
      child: SizedBox(width: 500, child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 72, width: 72,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: AppImage(icon, color: AppColors.secondary),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          if(title != null)
            Padding(padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
              child: Text(title ?? '', textAlign: TextAlign.center,
                style: textBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: AppColors.error))),

          Text(description, style: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge), textAlign: TextAlign.center),
          const SizedBox(height: Dimensions.paddingSizeLarge),

          isLoading ? const Center(child: AppLoader()) :
          Row(children: [
            Expanded(child: ButtonWidget(
              buttonText: isLogOut ? 'yes'.tr : 'no'.tr,
              transparent: true, showBorder: true,
              borderColor: Theme.of(context).accentTextColor,
              textColor: Theme.of(context).accentTextColor,
              onPressed: () => isLogOut ? onYesPressed() : onNoPressed != null ? onNoPressed!() : Get.back(),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(child: ButtonWidget(buttonText: isLogOut ? 'no'.tr : 'yes'.tr,
              onPressed: () => isLogOut ? Get.back() : onYesPressed())),
          ]),
        ]),
      )),
    );
  }
}
