import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/message/controllers/message_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class ContactWidget extends StatelessWidget {
  final String driverId;
   const ContactWidget({super.key, required this.driverId});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(
      builder: (rideController) {
        return  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [

          IconTapTarget(semanticLabel: 'chat'.tr,
              onTap: () => Get.find<MessageController>().createChannel(driverId,  Get.find<RideController>().tripDetails?.id),
              child: Padding(
                  padding: const EdgeInsetsDirectional.only(top:Dimensions.paddingSizeDefault,bottom:Dimensions.paddingSizeDefault, end: Dimensions.paddingSizeExtraLarge),
                child: SizedBox(width: Dimensions.iconSizeLarge, child: AppImage(Images.customerMessage, color: Theme.of(context).accentTextColor)),
              ),
          ),

          Container(width: 1,height: 25,color: Theme.of(context).hintColor.withValues(alpha:0.25),padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault)),

          IconTapTarget(semanticLabel: 'call'.tr,
              onTap: () async  =>  await _launchUrl("tel:${Get.find<RideController>().tripDetails!.driver!.phone}"),
            child: Padding(
                padding: const EdgeInsetsDirectional.only(start:Dimensions.paddingSizeLarge, top: Dimensions.paddingSizeSmall,bottom: Dimensions.paddingSizeSmall),
              child: SizedBox(width: Dimensions.iconSizeLarge, child: AppImage(Images.customerCall, color: Theme.of(context).accentTextColor)),
            ),
          ),

        ],);
      }
    );
  }

  Future<void> _launchUrl(String url) async {
    if (!await launchUrl(Uri.parse(url))) {
      throw 'Could not launch $url';
    }
  }
}
