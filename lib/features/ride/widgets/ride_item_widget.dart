import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class RideItemWidget extends StatefulWidget {
  final TripDetails? tripDetails;
  final int index;
  const RideItemWidget({super.key, required this.tripDetails, required this.index});

  @override
  State<RideItemWidget> createState() => _RideItemWidgetState();
}

class _RideItemWidgetState extends State<RideItemWidget> {
  /// Set while this item's tap is loading the trip, so a double tap can't push two screens.
  bool _isNavigating = false;

  TripDetails? get tripDetails => widget.tripDetails;

  Future<void> _onTap(RideController rideController) async {
    if(_isNavigating) return;
    setState(() => _isNavigating = true);
    try {
      await _openTrip(rideController);
    } finally {
      if(mounted) {
        setState(() => _isNavigating = false);
      }
    }
  }

  Future<void> _openTrip(RideController rideController) async {
    final Response value = await rideController.getRideDetails(tripDetails?.id ?? '');
    // tripDetails is no longer cleared before the request, so on failure it still holds
    // the previous trip; don't navigate on it.
    if(value.statusCode != 200 || rideController.tripDetails?.id != tripDetails?.id) {
      return;
    }
    _checkUserNeedSafety();

    if(rideController.tripDetails?.currentStatus == AppConstants.outForPickup || rideController.tripDetails?.currentStatus == AppConstants.ongoing) {
      rideController.updateRideCurrentState(rideController.tripDetails?.currentStatus == AppConstants.outForPickup ?  RideState.outForPickup : RideState.ongoingRide );
      // MapScreen.onMapCreated owns startLocationRecord() for these states.
      Get.find<MapController>().notifyMapController();
      Get.to(() => const MapScreen(fromScreen: MapScreenType.splash));

    }else if(rideController.tripDetails?.currentStatus == AppConstants.accepted){
      Get.offAll(()=> TripDetailsScreen(tripId: tripDetails?.id ?? ''));

    } else if(rideController.tripDetails?.currentStatus == AppConstants.pending) {
      if(rideController.tripDetails?.type == 'ride_request' || rideController.tripDetails?.type == 'shared_request'){
        Get.find<RideController>().updateRideCurrentState(RideState.findingRider);
        Get.find<RideController>().getBiddingList(tripDetails!.id!, 1);
        Get.find<MapController>().notifyMapController();
        Get.to(() => const MapScreen(fromScreen: MapScreenType.splash));

      }else{
        Get.to(() => TripDetailsScreen(tripId: tripDetails?.id ?? ''));
      }

    } else if (rideController.tripDetails?.currentStatus == AppConstants.completed || rideController.tripDetails?.currentStatus == AppConstants.cancelled) {
      if(rideController.tripDetails?.paymentStatus == 'unpaid'){
        // Load the fare first so PaymentScreen never shows (or pays) a previous trip's fare.
        final Response fareResponse = await rideController.getFinalFare(tripDetails?.id ?? '');
        if(fareResponse.statusCode == 200) {
          Get.off(() => const PaymentScreen());
        }
      }else{
        rideController.getRunningRideList();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      return InkWell(
        onTap: _isNavigating ? null : () => _onTap(rideController),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeExtraSmall,
          ),
          child: Container(
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                color: Theme.of(context).cardColor,
                boxShadow: [BoxShadow(
                  color: Theme.of(context).hintColor.withValues(alpha:.20),blurRadius: 1,
                  spreadRadius: 1,offset: const Offset(1,1),
                )]
            ),
            child: Row(children: [
              Container(
                decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha:.15),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)
                ),
                height: Dimensions.orderStatusIconHeight,width: Dimensions.orderStatusIconHeight,
                child: _isNavigating ?
                Center(child: SizedBox(height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).primaryColor),
                )) :
                Padding(padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  child: tripDetails?.currentStatus == 'pending' ?
                  AppImage(Images.searchImageIcon) :
                  ImageWidget(image: '${tripDetails?.vehicleCategory?.image}'),
                ),
              ),
              const SizedBox(width: Dimensions.paddingSizeDefault),

              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Flexible(child: Text('${'trip'.tr} # ${tripDetails?.refId}',style: textMedium)),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 3,
                      horizontal: Dimensions.paddingSizeExtraSmall,
                    ),
                    decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withValues(alpha:0.25),
                        borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)
                    ),
                    child: Text(
                      tripDetails?.currentStatus == 'pending' ? 'searching_driver'.tr : 'on_the_way'.tr,
                      style: textRegular.copyWith(fontSize: Dimensions.fontSizeExtraSmall),
                    ),
                  )
                ]),

                Text(DateConverter.isoStringToDateTimeString(tripDetails!.createdAt!),
                  style: textRegular.copyWith(
                    color: Theme.of(context).hintColor.withValues(alpha:.85),
                    fontSize: Dimensions.fontSizeSmall,
                  ),
                ),

                Text('${'total'.tr} ${PriceConverter.convertPrice(
                    (tripDetails?.parcelInformation?.payer == 'sender' && tripDetails?.currentStatus == 'ongoing') ?
                    tripDetails!.paidFare! :
                    tripDetails!.discountActualFare! > 0 ?
                    tripDetails!.discountActualFare! : tripDetails!.actualFare!
                )}',style: textRobotoRegular),
              ])),
            ]),
          ),
        ),
      );
    });
  }
}

void _checkUserNeedSafety(){
  if(Get.find<RideController>().tripDetails?.currentStatus == 'ongoing'){
    if(Get.find<RideController>().tripDetails?.customerSafetyAlert != null){
      Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.afterSendAlert);
    }else{
      Get.find<RideController>().remainingDistance(Get.find<RideController>().tripDetails?.id ?? '');
      Get.find<SafetyAlertController>().checkDriverNeedSafety();
    }
  }
}