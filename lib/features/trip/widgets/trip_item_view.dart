import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/refund_status_enum.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';

class TripItemView extends StatefulWidget {
  final TripDetails tripDetails;
  const TripItemView({super.key, required this.tripDetails});

  @override
  State<TripItemView> createState() => _TripItemViewState();
}

class _TripItemViewState extends State<TripItemView> {
  /// Set while this item's tap is loading the trip, so a double tap can't push two screens.
  bool _isNavigating = false;

  Future<void> _onTap() async {
    if(_isNavigating) return;
    setState(() => _isNavigating = true);
    try {
      await _openTrip(widget.tripDetails);
    } finally {
      if(mounted) {
        setState(() => _isNavigating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _isNavigating ? null : _onTap,
      child: Padding(padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Stack(children: [
            Container(width: 80, height: Get.height * 0.105,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.04) ,
              ),
              child: Center(child: Column(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                    child: widget.tripDetails.type != AppConstants.parcel ?
                    ImageWidget(
                      width: 60, height: 60,
                      image : '${widget.tripDetails.vehicleCategory?.image!}',
                      fit: BoxFit.cover,
                    ) :
                    AppImage(Images.parcel,height: 60,width: 30)
                ),

                Text(
                  widget.tripDetails.type == AppConstants.parcel ?
                  AppConstants.parcel.tr :
                  widget.tripDetails.type == AppConstants.sharedRide ?
                  'shared_trip'.tr :
                  widget.tripDetails.type == AppConstants.scheduleRequest ?
                  'schedule_trip'.tr :
                  'regular_trip'.tr,
                  style: textMedium.copyWith(
                    fontSize: Dimensions.fontSizeExtraSmall,
                    color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.7),
                  ),
                ),
              ])),
            ),

            if(_isNavigating)
              Positioned.fill(child: Center(child: SizedBox(height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).primaryColor),
              ))),

            Positioned(
              right: 0,
              child: Container(
                height: 20,width: 20,
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                decoration: BoxDecoration(
                    color:  widget.tripDetails.currentStatus == AppConstants.cancelled ?
                    Theme.of(context).colorScheme.error.withValues(alpha:0.15) :
                    widget.tripDetails.currentStatus == AppConstants.completed ?
                    Theme.of(context).colorScheme.surfaceTint.withValues(alpha:0.15) :
                    widget.tripDetails.currentStatus == 'returning' ?
                    Theme.of(context).colorScheme.surfaceContainer.withValues(alpha:0.15) :
                    widget.tripDetails.currentStatus == 'returned' ?
                    Theme.of(context).colorScheme.surfaceTint.withValues(alpha:0.15) :
                    Theme.of(context).colorScheme.tertiaryContainer.withValues(alpha:0.3) ,
                    shape: BoxShape.circle
                ),
                child: widget.tripDetails.currentStatus == AppConstants.cancelled ?
                AppImage(Images.crossIcon,color: Theme.of(context).colorScheme.error) :
                widget.tripDetails.currentStatus == AppConstants.completed ?
                AppImage(Images.selectedIcon,color: Theme.of(context).colorScheme.surfaceTint) :
                widget.tripDetails.currentStatus == 'returning' ?
                AppImage(Images.returnIcon,color: Theme.of(context).colorScheme.surfaceContainer) :
                widget.tripDetails.currentStatus == 'returned' ?
                AppImage(Images.returnIcon,color: Theme.of(context).colorScheme.surfaceTint) :
                AppImage(Images.ongoingMarkerIcon,color: Theme.of(context).colorScheme.tertiaryContainer),
              ),
            )
          ]),
          const SizedBox(width: Dimensions.paddingSizeSmall),

          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text (
                  '${'trip_id'.tr}: ${widget.tripDetails.refId}',
                  style: textRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: Theme.of(context).textTheme.bodyMedium?.color ,
                  ),
                ),

                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeThree)
                  ),
                  padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
                  child: Text(
                    DateConverter.isoStringToTripHistoryFormat(widget.tripDetails.createdAt!),
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall,
                      color: Theme.of(context).textTheme.bodyMedium?.color ,
                    ),
                  ),
                ),
              ]),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            Row(spacing: Dimensions.paddingSizeSmall, children: [
              if(widget.tripDetails.type != AppConstants.parcel)
              AppImage(
                Images.activityDirection,
                color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),height: 14,width: 14,
              ),

              Expanded(
                child: Text( widget.tripDetails.type == AppConstants.parcel ?
                widget.tripDetails.parcelInformation?.parcelCategoryName ?? '' :
                widget.tripDetails.destinationAddress ?? '',
                  style: textRegular.copyWith(
                    color: Get.isDarkMode ?
                    Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.9) :
                    Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.7),
                  ),overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

            SizedBox(width: Get.width*0.6, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              widget.tripDetails.estimatedFare!= null ?
              Text(PriceConverter.convertPrice(
                (
                    widget.tripDetails.currentStatus == AppConstants.cancelled || widget.tripDetails.currentStatus == AppConstants.completed ||
                    (widget.tripDetails.parcelInformation?.payer == AppConstants.sender && widget.tripDetails.currentStatus == AppConstants.ongoing) ||
                    widget.tripDetails.currentStatus == 'returning' || widget.tripDetails.currentStatus == 'returned'
                ) ?
                  widget.tripDetails.paidFare! :
                ( widget.tripDetails.discountActualFare! > 0 ? widget.tripDetails.discountActualFare! : widget.tripDetails.actualFare!),
              ),
                style: textRobotoBold.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ) :
              const SizedBox(),

              if((widget.tripDetails.parcelRefund?.status == RefundStatus.pending || widget.tripDetails.parcelRefund?.status == RefundStatus.approved))
                AppImage(Images.tripDetailsRefundIcon,height: 16,width: 16),

              if(widget.tripDetails.customerSafetyAlert != null)
                AppImage(Images.safelyShieldIcon1,height: 16,width: 16)

            ]))
          ])),
        ]),
      ),
    );
  }

}

const List<String> _activeStatuses = [
  AppConstants.pending, AppConstants.accepted, AppConstants.outForPickup, AppConstants.ongoing,
];

Future<void> _openTrip(TripDetails item) async {
  if(_activeStatuses.contains(item.currentStatus)){
    if(item.type == AppConstants.parcel){
      await _screenNavigationForParcel(item);
    }else if(item.type == AppConstants.scheduleRequest){
      await _screenNavigationForScheduleRide(item);
    }else{
      await _screenNavigationForRide(item);
    }

  }else if(item.currentStatus == AppConstants.completed && item.paymentStatus == AppConstants.unPaid){
    final Response response = await Get.find<RideController>().getFinalFare(item.id!);
    if(response.statusCode != 200) return;
    Get.to(()=> PaymentScreen(fromParcel: item.type == AppConstants.parcel));

  }else{
    Get.to(()=> TripDetailsScreen(tripId: item.id!));
  }
}

/// Loads [item] as the active trip and returns it, or null when the request failed.
/// The list item's status can be stale, so callers route on the returned (fresh) trip.
Future<TripDetails?> _loadActiveTrip(TripDetails item) async {
  final RideController rideController = Get.find<RideController>();
  final Response response = await rideController.getRideDetails(item.id!);
  // The active trip is kept on failure, so don't open the map for it.
  if(response.statusCode != 200 || rideController.tripDetails?.id != item.id) return null;
  return rideController.tripDetails;
}

Future<void> _screenNavigationForParcel(TripDetails item) async {
  final TripDetails? trip = await _loadActiveTrip(item);
  if(trip == null) return;
  if(!_activeStatuses.contains(trip.currentStatus)){
    // It finished or was cancelled since the list loaded.
    Get.to(()=> TripDetailsScreen(tripId: item.id!));
    return;
  }

  if(trip.currentStatus == AppConstants.accepted){
    Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.otpSent);
    Get.to(()=> const MapScreen(fromScreen: MapScreenType.parcel));

  }else if (trip.currentStatus == AppConstants.ongoing){
    Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.parcelOngoing);
    if(trip.parcelInformation?.payer == AppConstants.sender && trip.paymentStatus == AppConstants.unPaid){
      // Load the fare first so PaymentScreen never shows (or pays) a missing or previous fare.
      final Response fareResponse = await Get.find<RideController>().getFinalFare(item.id!);
      if(fareResponse.statusCode != 200) return;
      Get.off(()=>const PaymentScreen(fromParcel: true));

    }else{
      Get.to(()=> const MapScreen(fromScreen: MapScreenType.parcel));

    }
  }else{
    Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.findingRider);
    Get.to(()=> const MapScreen(fromScreen: MapScreenType.parcel));

  }
}

Future<void> _screenNavigationForRide(TripDetails item) async {
  final TripDetails? trip = await _loadActiveTrip(item);
  if(trip == null) return;
  if(!_activeStatuses.contains(trip.currentStatus)){
    Get.to(()=> TripDetailsScreen(tripId: item.id!));
    return;
  }

  if(trip.currentStatus == AppConstants.outForPickup){
    Get.find<RideController>().updateRideCurrentState(RideState.outForPickup);
  }else if (trip.currentStatus == AppConstants.ongoing){
    Get.find<RideController>().updateRideCurrentState(RideState.ongoingRide);
  }else{
    Get.find<RideController>().updateRideCurrentState(RideState.findingRider);
  }
  Get.to(()=> const MapScreen(fromScreen: MapScreenType.ride));
}

Future<void> _screenNavigationForScheduleRide(TripDetails item) async {
  if(item.currentStatus != AppConstants.outForPickup && item.currentStatus != AppConstants.ongoing){
    // Not live yet: TripDetailsScreen loads it into viewedTripDetails, leaving the active trip alone.
    Get.to(()=> TripDetailsScreen(tripId: item.id ?? ''));
    return;
  }

  final TripDetails? trip = await _loadActiveTrip(item);
  if(trip == null) return;
  if(trip.currentStatus == AppConstants.outForPickup){
    Get.find<RideController>().updateRideCurrentState(RideState.outForPickup);
  }else if(trip.currentStatus == AppConstants.ongoing){
    Get.find<RideController>().updateRideCurrentState(RideState.ongoingRide);
  }else{
    Get.to(()=> TripDetailsScreen(tripId: item.id!));
    return;
  }
  Get.to(()=> const MapScreen(fromScreen: MapScreenType.ride));
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
