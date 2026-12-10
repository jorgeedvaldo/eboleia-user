import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_pop_scope_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/loader_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/payment/screens/review_screen.dart';
import 'package:ride_sharing_user_app/features/refund_request/screens/refund_request_screen.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/safety_alert_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/set_destination/widget/schedule_date_time_picker_widget.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/parcel_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/parcel_proof_image_view.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/parcel_returning_process_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/refund_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/trip_details.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/trip_details_top_section_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/trip_safety_sheet_details_widget.dart';
import 'package:ride_sharing_user_app/helper/trip_details_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class TripDetailsScreen extends StatefulWidget {
  final String tripId;
  final bool fromNotification;
  const TripDetailsScreen({super.key, required this.tripId,this.fromNotification = false});

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {

  JustTheController toolTipController = JustTheController();

  @override
  void initState() {
    // Loads into viewedTripDetails so viewing a trip never replaces or clears the active trip.
    // fromNotification callers have already loaded this trip, so it is reused without a refetch.
    Get.find<RideController>().enterTripDetailsView();
    Get.find<RideController>().getViewedTripDetails(widget.tripId, useLoadedTrip: widget.fromNotification);
    super.initState();
  }

  @override
  void dispose() {
    Get.find<RideController>().exitTripDetailsView();
    toolTipController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: CustomPopScopeWidget(
        child: Scaffold(
          body: GetBuilder<RideController>(builder: (rideController){
            final TripDetails? trip = rideController.viewedTripDetails?.id == widget.tripId ? rideController.viewedTripDetails : null;
            if(trip?.customerSafetyAlert != null){
              showToolTips();
            }
            return BodyWidget(
                appBar: AppBarWidget(
                  title: (trip?.currentStatus ?? '').tr,
                  subTitle: trip != null ?
                  '${trip.type == 'parcel' ? 'parcel'.tr : 'trip'.tr} #${trip.refId}' : '',
                  showBackButton: true, centerTitle: true,
                ),
                body: GetBuilder<TripController>(builder: (activityController) {
                  return trip != null ?
                  Stack(children: [
                    Column(children: [
                      Expanded(child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                          child: Column(children: [
                            const SizedBox(height: Dimensions.paddingSizeSmall),

                            TripDetailsTopSectionWidget(tripDetails: trip),
                            const SizedBox(height: Dimensions.paddingSizeSmall),

                            trip.type == 'parcel' ?
                            ParcelDetailsWidget(tripDetails: trip) :
                            TripDetailWidget(tripDetails: trip),

                            const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                            if(trip.parcelRefund != null)...[
                              RefundDetailsWidget()
                            ],
                            const SizedBox(height: Dimensions.paddingSizeDefault),

                            if(TripDetailsHelper.isShowRefundRequestButton(trip))...[

                              Text('if_your_parcel_is_damaged'.tr,style: textRegular.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: Theme.of(context).colorScheme.secondaryFixedDim
                              ),textAlign: TextAlign.center),
                              const SizedBox(height: Dimensions.paddingSizeSeven),

                              InkWell(
                                onTap: ()=> Get.to(()=> RefundRequestScreen(tripId: widget.tripId)),
                                child: Text('refund_request'.tr, style: textRegular.copyWith(
                                    decoration: TextDecoration.underline,
                                    decorationColor: Theme.of(context).colorScheme.inverseSurface,
                                    color: Theme.of(context).colorScheme.inverseSurface
                                )),
                              ),
                              const SizedBox(height: Dimensions.paddingSizeDefault),
                            ],

                            if(((trip.pickupProofImages ?? []).isNotEmpty) && trip.type == 'parcel')...[
                              ParcelProofImageView(proofImages: trip.pickupProofImages ?? [], isPickupProofImage: true),

                              const SizedBox(height: Dimensions.paddingSizeSmall)
                            ],

                            if(((trip.deliveryProofImages ?? []).isNotEmpty) && trip.type == 'parcel')...[
                              ParcelProofImageView(proofImages: trip.deliveryProofImages ?? [], isPickupProofImage: false),

                              const SizedBox(height: Dimensions.paddingSizeSmall)
                            ],

                            if(trip.type == 'scheduled_request')...[
                              _ShowScheduleTripEditCancelButton(tripId: widget.tripId),
                              const SizedBox(height: Dimensions.paddingSizeDefault),
                            ],

                          ]),
                        ),
                      )),
                      const SizedBox(height: Dimensions.paddingSizeSmall),

                      if(trip.currentStatus == 'returning' && trip.type == 'parcel')...[
                        ParcelReturningProcessWidget()
                      ],

                      TripDetailsHelper.isReviewButtonShow(trip) ?
                      Container(
                        decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.1), blurRadius: 2,spreadRadius: 3,offset: Offset(0, -2))]
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
                        child: ButtonWidget(
                          icon: Icons.star_border,
                          buttonText: 'give_review'.tr,
                          onPressed: () => Get.to(() => ReviewScreen(tripId: widget.tripId)),
                        ),
                      ) : const SizedBox()
                    ]),

                    if(trip.customerSafetyAlert != null)
                      Positioned(
                        right: Dimensions.paddingSizeDefault *2,
                        height: Get.height * 0.2,
                        child: JustTheTooltip(
                          backgroundColor: Get.isDarkMode ?
                          Theme.of(context).primaryColor :
                          Theme.of(context).textTheme.bodyMedium!.color,
                          controller: toolTipController,
                          preferredDirection: AxisDirection.right,
                          tailLength: 10,
                          tailBaseWidth: 20,
                          content: Container(width: Get.width * 0.5,
                            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                            child: Text(
                              'tap_to_see_safety_details'.tr,
                              style: textRegular.copyWith(
                                color: AppColors.secondary, fontSize: Dimensions.fontSizeSmall,
                              ),
                            ),
                          ),
                          child: IconTapTarget(semanticLabel: 'safety'.tr,
                            onTap: ()=> Get.materialBottomSheet(
                              isScrollControlled: true,
                              TripSafetySheetDetailsWidget(tripDetails: trip),
                              backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                            ),
                            child: AppImage(Images.safelyShieldIcon3,height: 24,width: 24),
                          ),
                        ),
                      ),

                    if(TripDetailsHelper.isShowSafetyFeature(trip))
                      Positioned(
                        bottom: Get.height * 0.1, right: 10,
                        child: IconTapTarget(semanticLabel: 'safety'.tr,
                          onTap: (){
                            Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.initialState);
                            Get.materialBottomSheet(
                              isScrollControlled: true,
                              const SafetyAlertBottomSheetWidget(fromTripDetailsScreen: true),
                              backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                            );
                          },
                          child: AppImage(Images.safelyShieldIcon3,height: 40,width: 40),
                        ),
                      )
                  ]) :
                  rideController.detailsError ?
                  Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const NoDataWidget(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraOverLarge),
                      child: ButtonWidget(
                        buttonText: 'retry'.tr,
                        onPressed: () => rideController.getViewedTripDetails(widget.tripId, isUpdate: true),
                      ),
                    ),
                  ])) :
                  const LoaderWidget();
                }),
              );
          }),
        ),
      ),
    );
  }

  void showToolTips(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      Future.delayed(const Duration(milliseconds: 500)).then((_){
        toolTipController.showTooltip();
      });
    });
  }

}

class _ShowScheduleTripEditCancelButton extends StatelessWidget {
  final String tripId;
  const _ShowScheduleTripEditCancelButton({required this.tripId});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      final TripDetails? trip = rideController.viewedTripDetails;
      return Column(children: [
        if(trip?.currentStatus == 'pending')
          ButtonWidget(
            buttonText: 'edit_schedule'.tr,
            onPressed: () => Get.materialBottomSheet(ScheduleDateTimePickerWidget(fromSetDestinationScreen: true, tripId: tripId),enableDrag: false, isScrollControlled: true),
          ),

        if(trip?.currentStatus != 'cancelled')
          GetBuilder<RideController>(builder: (rideController){
            return rideController.isStatusUpdating ?
            CircularProgressIndicator(color: Theme.of(context).primaryColor) :
            ButtonWidget(
              backgroundColor: Theme.of(context).cardColor,
              textColor: Theme.of(context).colorScheme.error,
              buttonText: 'cancel_trip'.tr,
              onPressed: () {
                Get.find<RideController>().tripStatusUpdate(tripId, 'cancelled', 'ride_request_cancelled_successfully','').then((value){
                  if(value.statusCode == 200){
                    Get.offAll(const DashboardScreen());
                  }
                });
              },
            );
          })
      ]);
    });
  }
}


