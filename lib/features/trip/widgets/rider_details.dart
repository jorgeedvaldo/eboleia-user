import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/contact_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';

class ActivityScreenRiderDetails extends StatelessWidget {
  /// The trip to show; null shows the active trip ([RideController.tripDetails]).
  final TripDetails? trip;
  const ActivityScreenRiderDetails({super.key, this.trip});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      final TripDetails? tripDetails = trip ?? rideController.tripDetails;
      String ratting = tripDetails?.driverAvgRating != null ?
      double.parse(tripDetails!.driverAvgRating!).toStringAsFixed(1) : "0";

      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
          border: Border.all(width: .75, color: Theme.of(context).hintColor.withValues(alpha:0.25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                child: ImageWidget(height: 50, width: 50,
                  image: tripDetails?.driver != null ? '${Get.find<ConfigController>().config!.imageBaseUrl!.profileImageDriver}'
                      '/${tripDetails!.driver!.profileImage}' : '',
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tripDetails?.driver != null ?
                SizedBox(width: 100,
                  child: Text(
                    '${tripDetails?.driver?.firstName ?? ''} ${tripDetails?.driver?.lastName ?? ''}',
                    style: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge,color: Theme.of(context).textTheme.bodyMedium?.color),
                    overflow: TextOverflow.ellipsis,
                  ),
                ) :
                const SizedBox(),

                Text.rich(TextSpan(
                  style: textRegular.copyWith(
                    fontSize: Dimensions.fontSizeLarge,
                    color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8),
                  ),
                  children:  [
                    WidgetSpan(
                      child: Icon(Icons.star,color: Theme.of(context).colorScheme.primaryContainer,size: 15),
                      alignment: PlaceholderAlignment.middle,
                    ),

                    TextSpan(text: ratting, style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyMedium?.color)),
                  ],
                )),
              ]),

              Container(
                width: 1,height: 25,
                color: Theme.of(context).hintColor.withValues(alpha:0.25),
                margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
              ),

              ContactWidget(driverId: tripDetails?.driver?.id ?? '0'),
            ]),
          ),

          Divider(height: 1,color: Theme.of(context).hintColor.withValues(alpha:0.25)),

          Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              child: tripDetails != null && tripDetails.vehicle != null ?
              Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    tripDetails.vehicle != null ? tripDetails.vehicle!.model!.name! : '',
                    style: textMedium.copyWith(fontSize: Dimensions.fontSizeDefault,color: Theme.of(context).textTheme.bodyMedium?.color),
                    overflow: TextOverflow.ellipsis,
                  ),

                  Text.rich(overflow: TextOverflow.ellipsis, TextSpan(
                      style: textRegular.copyWith(fontSize: Dimensions.fontSizeLarge,
                      color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.7)),
                      children:  [
                      TextSpan(
                        text: tripDetails.vehicle!.licencePlateNumber,
                        style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                      ),
                    ],
                  )),
                ]),

                const Spacer(),

                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    color: tripDetails.vehicle?.model?.image != null ? Theme.of(context).hintColor.withValues(alpha:0.25) : null,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeThree),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Dimensions.radiusOverLarge),
                    child: ImageWidget(height: 50, width: 50,
                      image: tripDetails.vehicle != null ?
                      '${Get.find<ConfigController>().config!.imageBaseUrl!.vehicleModel!}/${tripDetails.vehicle!.model!.image!}' : '',
                    ),
                  ),
                ),
              ]) :
              const SizedBox(),
          ),
        ]),
      );
    });
  }
}
