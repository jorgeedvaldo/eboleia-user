import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/safety_alert_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'safety_radio_button.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class PredefineAlertContentWidget extends StatefulWidget {
  final bool fromTripDetailsScreen;
  const PredefineAlertContentWidget({super.key, this.fromTripDetailsScreen = false});

  @override
  State<PredefineAlertContentWidget> createState() => _PredefineAlertContentWidgetState();
}

class _PredefineAlertContentWidgetState extends State<PredefineAlertContentWidget> {
  final TextEditingController controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    Get.find<SafetyAlertController>().clearReportedAgainst();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Widget _againstItem(BuildContext context, SafetyAlertController safetyController, {required String id, required String name, required String role, required String image}) {
    bool isSelected = safetyController.selectedReportedAgainst.contains(id);
    return InkWell(
      onTap: ()=> safetyController.toggleReportedAgainst(id),
      child: Container(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
          border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
        ),
        child: Row(spacing: Dimensions.paddingSizeSmall, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(50),
            child: ImageWidget(height: 36, width: 36, image: image),
          ),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(name, style: textMedium.copyWith(fontSize: Dimensions.fontSizeDefault), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(role, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor)),
          ])),
          Container(
            height: 20, width: 20,
            decoration: BoxDecoration(
              color: isSelected ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(6),
              border: isSelected ? null : Border.all(color: Theme.of(context).hintColor),
            ),
            child: isSelected ? const Icon(Icons.check, color: AppColors.secondary, size: 16) : null,
          ),
        ]),
      ),
    );
  }

  Widget _againstSection(BuildContext context, SafetyAlertController safetyController) {
    final trip = Get.find<RideController>().currentTripDetails;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Dimensions.paddingSizeSmall, children: [
      Text('against_to'.tr, style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),

      for(final booking in trip?.otherBookings ?? <OtherBookings>[])
        if(booking.customerId != null && (booking.tripStatus == AppConstants.ongoing || booking.tripStatus == AppConstants.completed))
          _againstItem(context, safetyController,
            id: booking.customerId!,
            name: booking.customerName ?? '',
            role: 'passenger'.tr,
            image: booking.customerImage ?? '',
          ),

      if(trip?.driver?.id != null)
        _againstItem(context, safetyController,
          id: trip!.driver!.id!,
          name: '${trip.driver!.firstName ?? ''} ${trip.driver!.lastName ?? ''}'.trim(),
          role: 'driver'.tr,
          image: '${Get.find<ConfigController>().config!.imageBaseUrl!.profileImageDriver}/${trip.driver!.profileImage ?? ''}',
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final bool isSharedTrip = Get.find<RideController>().currentTripDetails?.type == AppConstants.sharedRide;

    return GetBuilder<SafetyAlertController>(builder: (safetyAlertController){
      return Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
          child: Column(mainAxisSize: MainAxisSize.min,spacing: Dimensions.paddingSizeSmall, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if(isSharedTrip)
              _againstSection(context, safetyAlertController),

            Text('select_safety_alert_reason'.tr,style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),

            Flexible(
              child: ListView.separated(
                itemCount: safetyAlertController.safetyAlertReasonModel?.data?.length ?? 0,
                shrinkWrap: true,
                itemBuilder: (context, index){
                  return InkWell(
                    onTap: (){
                      safetyAlertController.selectSafetyReason(index);
                    },
                    child: SafetyRadioButton(
                      isSelected: safetyAlertController.safetyAlertReasonModel?.data?[index].isActive ?? false ,
                      text: safetyAlertController.safetyAlertReasonModel?.data?[index].reason ?? '',
                    ),
                  );
                },
                separatorBuilder: (context, index){
                  return const SizedBox(height: Dimensions.paddingSizeSmall);
                },
              ),
            ),

            Text('comments'.tr,style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),

            TextField(
              cursorColor: Theme.of(context).primaryColor,
              controller: controller,
              decoration: InputDecoration(
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                  borderSide: BorderSide(width: 0.5, color: Theme.of(context).hintColor.withValues(alpha:0.5)),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                  borderSide: BorderSide(width: 0.5, color: Theme.of(context).hintColor.withValues(alpha:0.5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                  borderSide: BorderSide(width: 0.5, color: Theme.of(context).hintColor.withValues(alpha:0.5)),
                ),
                hintText: 'type_here_your_safety_alert_reason'.tr,
                hintStyle: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor),
              ),
              maxLines: 2,

            ),

            safetyAlertController.isStoring ?
            SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0):
            ButtonWidget(
              buttonText: 'send_alert'.tr,
              onPressed: (){
                if(isSharedTrip && safetyAlertController.selectedReportedAgainst.isEmpty){
                  showCustomSnackBar('select_at_least_one_against'.tr);
                  return;
                }
                safetyAlertController.storeSafetyAlert(
                  controller.text,
                  reportedAgainst: isSharedTrip ? safetyAlertController.selectedReportedAgainst.toList() : null,
                ).then((value){
                  if(value){
                    Get.back();
                    if(!widget.fromTripDetailsScreen){
                      Get.find<RideController>().showSafetyAlertTooltip();
                    }
                    Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.afterSendAlert,isUpdate: false);
                    Get.showSnackbar(GetSnackBar(
                      dismissDirection: DismissDirection.horizontal,
                      isDismissible: false,
                      duration: Duration(seconds: 15),
                      backgroundColor: Get.isDarkMode ? Colors.white : Theme.of(Get.context!).textTheme.titleMedium!.color!,
                      messageText: GetBuilder<SafetyAlertController>(builder: (safetyAlertController){
                        return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(
                              '${'safety_alert_send_to'.tr} ${Get.find<ConfigController>().config?.businessName}',
                              style: textMedium.copyWith(color: Get.isDarkMode ? Theme.of(Get.context!).textTheme.titleMedium!.color : Colors.white, fontSize: Dimensions.fontSizeSmall)
                          ),

                          Row(spacing: Dimensions.paddingSizeSmall, children: [
                            InkWell(
                              onTap: (){
                                Get.back();
                                Get.materialBottomSheet(
                                  isScrollControlled: true,
                                  const SafetyAlertBottomSheetWidget(),
                                  backgroundColor: Theme.of(Get.context!).cardColor,isDismissible: false,
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall ,horizontal: Dimensions.paddingSizeSmall),
                                decoration: BoxDecoration(
                                  color: Theme.of(Get.context!).cardColor,
                                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                                ),
                                child: Text('view'.tr,style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
                              ),
                            ),

                            safetyAlertController.isLoading ?
                            CircularProgressIndicator(color: Theme.of(context).primaryColor) :
                            InkWell(
                              onTap: ()=> safetyAlertController.undoSafetyAlert(),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall ,horizontal: Dimensions.paddingSizeSmall),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Theme.of(Get.context!).cardColor),
                                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                                ),
                                child: Text('undo'.tr,style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall,color: Theme.of(Get.context!).cardColor)),
                              ),
                            )
                          ])

                        ]);
                      }),

                    ));
                  }
                });
              },
            ),

            Center(child: InkWell(
              onTap:()=> Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.initialState),
              child: Text(
                'go_back'.tr,
                style: textRegular.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: Theme.of(context).colorScheme.surfaceContainer,
                  color: Theme.of(context).colorScheme.surfaceContainer,
                ),
              ),
            )),
            const SizedBox(height: Dimensions.paddingSizeSmall)
          ]),
        ),
      );
    });
  }
}
