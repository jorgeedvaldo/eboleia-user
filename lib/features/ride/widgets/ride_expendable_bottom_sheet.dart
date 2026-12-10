import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widget/accepting_ongoing_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/map/widget/initial_widget.dart';
import 'package:ride_sharing_user_app/features/map/widget/otp_sent_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/map/widget/risefare_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/finding_rider_widget.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/tolltip_widget.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/ride/widgets/confirmation_trip_dialog.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/rider_details.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class RideExpendableBottomSheet extends StatefulWidget {
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const RideExpendableBottomSheet({super.key, required this.expandableKey});

  @override
  State<RideExpendableBottomSheet> createState() => _RideExpendableBottomSheetState();
}

class _RideExpendableBottomSheetState extends State<RideExpendableBottomSheet> {
  bool isFinished = false;

  @override
  void initState() {
    super.initState();
  }
  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      return Container(
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          color: Theme.of(context).canvasColor,
          borderRadius : const BorderRadius.only(
            topLeft: Radius.circular(Dimensions.paddingSizeDefault),
            topRight : Radius.circular(Dimensions.paddingSizeDefault),
          ),
          boxShadow: [BoxShadow(
            color: Theme.of(context).hintColor,
            blurRadius: 5, spreadRadius: 1, offset: const Offset(0,2),
          )],
        ),
        child: Padding(
            padding:  const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
            child : Column(mainAxisSize: MainAxisSize.min, children: [
              Container(height: 7, width: 70, decoration: BoxDecoration(
                color: Theme.of(context).highlightColor,
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
              )),

              const Padding(
                padding:  EdgeInsets.fromLTRB(
                  Dimensions.paddingSizeDefault,Dimensions.paddingSizeSmall,
                  Dimensions.paddingSizeDefault,Dimensions.paddingSizeDefault,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween),
              ),

              GetBuilder<LocationController>(builder: (locationController) {
                String firstRoute = '';
                String secondRoute = '';
                final List<String> extraRoute = rideController.tripDetails?.intermediateAddressList ?? [];
                if(extraRoute.isNotEmpty) {
                  firstRoute = extraRoute[0];
                }
                if(extraRoute.isNotEmpty && extraRoute.length > 1) {
                  secondRoute = extraRoute[1];
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    (rideController.currentRideState == RideState.initial) ?
                    InitialWidget(expandableKey: widget.expandableKey) :

                    (rideController.currentRideState == RideState.riseFare) ?
                    RaiseFareBottomSheet(expandableKey: widget.expandableKey) :

                    (rideController.currentRideState == RideState.findingRider) ?
                    FindingRiderWidget(expandableKey: widget.expandableKey, fromPage: FindingRide.ride) :

                    (rideController.currentRideState == RideState.outForPickup || rideController.currentRideState == RideState.ongoingRide) ?
                    AcceptingAndOngoingBottomSheet(
                      firstRoute: firstRoute,
                      secondRoute: secondRoute, expandableKey: widget.expandableKey,
                    ) :

                    (rideController.currentRideState == RideState.otpSent) ?
                    OtpSentBottomSheet(
                      firstRoute: firstRoute,
                      secondRoute: secondRoute,expandableKey: widget.expandableKey,
                    ):

                    (rideController.currentRideState == RideState.ongoingRide) ?
                    GestureDetector(
                      onTap: () {
                        showDialog(context: context, builder: (_) {
                          return ConfirmationDialogWidget(icon: Images.endTrip,
                            description: 'end_this_trip_at_your_destination'.tr, onYesPressed: () async {
                              Get.back();
                              final String? tripId = rideController.tripDetails?.id;
                              if(tripId == null) return;
                              Get.materialDialog(const ConfirmationTripDialog(isStartedTrip: false), barrierDismissible: false);
                              // Open payment only with the final fare; retries while the server is still completing the ride.
                              final Response fareResponse = await rideController.getFinalFareWhenCompleted(tripId);
                              if(Get.isDialogOpen == true) Get.back();
                              if(fareResponse.statusCode != 200) return; // ApiChecker already showed the error.
                              if(rideController.finalFare == null) {
                                showCustomSnackBar('something_went_wrong_please_try_again'.tr);
                                return;
                              }
                              // The trip-completed socket/FCM event may already be opening payment.
                              if(!rideController.applyTripStatus(tripId, AppConstants.completed)) return;
                              rideController.stopLocationRecord();
                              rideController.updateRideCurrentState(RideState.completeRide);
                              Get.find<MapController>().notifyMapController();
                              Get.off(()=>const PaymentScreen());
                            },
                          );
                        });
                      },
                      child: Column(children: [
                        TollTipWidget(title: 'trip_is_ongoing'.tr),
                        const SizedBox(height: Dimensions.paddingSizeDefault),

                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
                          child: Text.rich(TextSpan(
                            style: textRegular.copyWith(
                                fontSize: Dimensions.fontSizeLarge,
                                color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8)
                            ),
                            children:  [
                              TextSpan(
                                text: "the_car_just_arrived_at".tr,
                                style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                              ),

                              TextSpan(text: " ".tr),

                              TextSpan(
                                text: "your_destination".tr,
                                style: textMedium.copyWith(
                                  fontSize: Dimensions.fontSizeDefault,
                                  color: Theme.of(context).accentTextColor,
                                ),
                              ),
                            ],
                          )),
                        ),

                        const ActivityScreenRiderDetails(),
                        const SizedBox(height: Dimensions.paddingSizeDefault),
                      ]),
                    ) :
                    const SizedBox(),

                  ]),
                );
              }),
            ])
        ),
      );
    });
  }
}
