import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/settings/domain/html_enum_types.dart';
import 'package:ride_sharing_user_app/features/settings/screens/policy_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/extensin_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class ProcessButtonWidget extends StatelessWidget {
  final FocusNode pickLocationFocus;
  final FocusNode destinationLocationFocus;
  const ProcessButtonWidget({super.key, required this.pickLocationFocus, required this.destinationLocationFocus});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      return GetBuilder<LocationController>(builder: (locationController){
        return Container(
          color: Theme.of(context).cardColor,
          child: Column(mainAxisSize: MainAxisSize.min,children: [
            if(rideController.rideType == RideType.shared)
              Container(
                width: double.infinity,
                color: Theme.of(context).cardColor,
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                    children: [
                      TextSpan(text: '#${'note'.tr} : ', style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.titleMedium?.color?.withValues(alpha: 0.7))),
                      TextSpan(text: '${'if_no_one_joins_your_trip_note'.tr} ', style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.titleMedium?.color?.withValues(alpha: 0.7))),
                      TextSpan(
                        text: 'view_terms_and_condition'.tr,
                        style: textMedium.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: context.customThemeColors.infoColor,
                          decoration: TextDecoration.underline,
                          decorationColor: context.customThemeColors.infoColor,
                        ),
                        recognizer: TapGestureRecognizer()..onTap = () {
                          Get.to(() => PolicyScreen(
                            htmlType: HtmlType.termsAndConditions,
                            image: Get.find<ConfigController>().config?.termsAndConditions?.image ?? '',
                          ));
                        },
                      ),
                    ],
                  ),
                ),
              ),

            rideController.loading ?
            SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
            ButtonWidget(
              onPressed: () {
                if(Get.find<ConfigController>().config!.maintenanceMode != null &&
                    Get.find<ConfigController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
                    Get.find<ConfigController>().config!.maintenanceMode!.selectedMaintenanceSystem!.userApp == 1
                ){
                  showCustomSnackBar('maintenance_mode_on_for_ride'.tr,isError: true);
                }else{
                  if(locationController.fromAddress == null ||
                      locationController.fromAddress!.address == null ||
                      locationController.fromAddress!.address!.isEmpty) {
                    showCustomSnackBar('pickup_location_is_required'.tr);
                    FocusScope.of(context).requestFocus(pickLocationFocus);
                  }else if(locationController.pickupLocationController.text.isEmpty) {
                    showCustomSnackBar('pickup_location_is_required'.tr);
                    FocusScope.of(context).requestFocus(pickLocationFocus);
                  }else if(locationController.toAddress == null ||
                      locationController.toAddress!.address == null ||
                      locationController.toAddress!.address!.isEmpty) {
                    showCustomSnackBar('destination_location_is_required'.tr);
                    FocusScope.of(context).requestFocus(destinationLocationFocus);
                  }else if(locationController.destinationLocationController.text.isEmpty) {
                    showCustomSnackBar('destination_location_is_required'.tr);
                    FocusScope.of(context).requestFocus(destinationLocationFocus);
                  }else{
                    rideController.getEstimatedFare(false).then((value) {
                      if(value.statusCode == 200) {
                        Get.to(() => const MapScreen(
                          fromScreen: MapScreenType.ride,
                          isShowCurrentPosition: false,
                        ));
                        Get.find<RideController>().updateRideCurrentState(RideState.initial);
                      }
                    });

                  }
                }
              },
              buttonText: 'proceed_to_next'.tr,
              margin: EdgeInsets.all(Dimensions.paddingSizeSmall),
              backgroundColor: _isProceedButtonActive(locationController) ?
              Theme.of(context).hintColor.withValues(alpha: 0.5) :
              Theme.of(context).primaryColor,
              radius: Dimensions.paddingSizeSmall,
            )
          ]),
        );
      });
    });
  }
}

bool _isProceedButtonActive(LocationController locationController){
  if(
  locationController.fromAddress == null || locationController.fromAddress!.address == null ||
      locationController.fromAddress!.address!.isEmpty || locationController.pickupLocationController.text.isEmpty ||
      locationController.toAddress == null || locationController.toAddress!.address == null ||
      locationController.toAddress!.address!.isEmpty || locationController.destinationLocationController.text.isEmpty
  ){
    return true;
  }else{
    return false;
  }
}