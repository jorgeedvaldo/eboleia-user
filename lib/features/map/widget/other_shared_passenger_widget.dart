import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class OtherSharedPassengerWidget extends StatelessWidget {
  const OtherSharedPassengerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      return rideController.tripDetails?.otherBookings != null ?
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.15))
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            'other_shared_passenger'.tr,
            style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).hintColor,
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.radiusOverLarge),
              child: ImageWidget(height: 36, width: 36, image: rideController.tripDetails?.otherBookings?[0].customerImage ?? ''),
            ),
            const SizedBox(width: Dimensions.paddingSizeSmall),

            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                rideController.tripDetails?.otherBookings?[0].customerName ?? '',
                style: textMedium.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyMedium?.color),
                overflow: TextOverflow.ellipsis,
              ),

              if(rideController.tripDetails?.otherBookings?[0].dropOffLocation != null)...[
                Text(
                  'drop_off_location'.tr,
                  style: textRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall, color: Theme.of(context).hintColor),
                ),

                Text(
                  rideController.tripDetails?.otherBookings?[0].dropOffLocation ?? '',
                  style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium?.color),
                  overflow: TextOverflow.ellipsis,
                ),
              ]
              else
              Text(
                (rideController.tripDetails?.otherBookings?[0].tripStatus ?? '').tr,
                style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium?.color),
                overflow: TextOverflow.ellipsis,
              ),

            ])),
          ]),
        ]),
      ) :
      Text(
        'we_are_looking_for_another_passenger_along_your_route'. tr,
        style: textRegular.copyWith(color: Get.isDarkMode ? Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7) : Theme.of(context).textTheme.titleMedium?.color?.withValues(alpha: 0.7)),
      );
    });

  }
}
