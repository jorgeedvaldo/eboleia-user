import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

class LevelCompleteDialogWidget extends StatelessWidget {
  final String? levelName;
  final String? rewardType;
  final String? reward;
  const LevelCompleteDialogWidget({
    super.key,
    required this.levelName,
    required this.rewardType,
    required this.reward
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      surfaceTintColor: Theme.of(context).cardColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault)),
      child: Column(mainAxisSize: MainAxisSize.min,
        children: [
          Align(alignment: AlignmentDirectional.topEnd,
            child: IconTapTarget(semanticLabel: 'close'.tr, onTap: ()=> Get.back(), child: Container(
              decoration: BoxDecoration(color: Theme.of(context).hintColor.withValues(alpha:0.2),
                borderRadius: BorderRadius.circular(50),
              ),
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
              margin: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: AppImage(
                Images.crossIcon,
                height: Dimensions.paddingSizeSmall,
                width: Dimensions.paddingSizeSmall,
                color: Theme.of(context).cardColor,
              ),
            )),
          ),

          Padding(
            padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeOverLarge,start: Dimensions.paddingSizeOverLarge,bottom: Dimensions.paddingSizeSmall),
            child: SizedBox(width: Get.width,
              child: Column(mainAxisSize:MainAxisSize.min, children: [
                Text('${'congratulations'.tr} !',style: textBold.copyWith(
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                )),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                AppImage(Images.levelUpAwardIcon, height: 70, width: 70),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                if(rewardType == 'wallet' || rewardType == 'loyalty_points')...[
                  Text('${'you_have_earned'.tr} '
                      '${rewardType == 'wallet' ?
                  PriceConverter.convertPrice(double.parse(reward ?? '0')) :
                  '${double.parse(reward ?? '0').toInt()} ${'points'.tr}'}',
                    style: textRobotoBold.copyWith(color: Theme.of(context).textTheme.bodyLarge!.color),
                  ),
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                ],

                Text((levelName?.isNotEmpty ?? false) ? '${'level_award_note'.tr}$levelName' : 'maximum_level_note'.tr,
                  style: textRegular.copyWith(color: Theme.of(context).hintColor),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                ButtonWidget(buttonText: 'ok'.tr, onPressed: ()=> Get.back(),

                  margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall,horizontal: 40),
                ),


              ]),
            ),
          ),
        ],
      ),
    );
  }
}
