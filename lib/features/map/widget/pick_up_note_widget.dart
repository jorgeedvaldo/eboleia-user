import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:intl/intl.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/set_destination/widget/schedule_date_time_picker_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/ride_controller_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class PickUpNoteWidget extends StatefulWidget {
  const PickUpNoteWidget({super.key});

  @override
  State<PickUpNoteWidget> createState() => _PickUpNoteWidgetState();
}

class _PickUpNoteWidgetState extends State<PickUpNoteWidget> {
  bool _isExpanded = false;


  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      return Column(children: [
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).hintColor.withValues(alpha:0.06),
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
          ),
          child: Column(children: [
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('pickup_time_and_note'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault)),

                  Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 20),
                ]),
              ),
            ),

            if(_isExpanded) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                child: Column(children: [
                  rideController.rideType == RideType.scheduled ?
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(spacing: Dimensions.paddingSizeExtraSmall, children: [
                      AppImage(
                        Images.scheduleCalenderIcon,
                        height: 14,width: 14,
                      ),
                      Text(
                        DateFormat('E, d MMM').format(RideControllerHelper.dateFormatToShow(rideController.scheduleTripDate)),
                        style: textBold.copyWith(fontSize: Dimensions.fontSizeSmall),
                      ),
                    ]),

                    Row(spacing: Dimensions.paddingSizeExtraSmall, children: [
                      AppImage(
                        Images.clockIcon,
                        height: 14,width: 14,
                      ),
                      Text(
                        DateFormat('hh:mm a').format(RideControllerHelper.timeFormatToShow(rideController.scheduleTripTime)),
                        style: textBold.copyWith(fontSize: Dimensions.fontSizeSmall),
                      ),
                    ])
                  ]) :
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Text('pickup_time'.tr, style: textRegular.copyWith(color: Theme.of(context).hintColor))),

                    InkWell(
                      onTap: (){
                        if(Get.find<ConfigController>().config?.scheduleTripStatus ?? false){
                          Get.materialBottomSheet(const ScheduleDateTimePickerWidget(),enableDrag: false, isScrollControlled: true);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Dimensions.radiusOverLarge),
                          border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha: 0.1)),
                        ),
                        child: Row(spacing: Dimensions.paddingSizeExtraSmall, children: [
                          AppImage(
                            Images.clockIcon,
                            height: 14,width: 14,
                          ),
                          Text(
                            'pickup_now'.tr,
                            style: textBold.copyWith(fontSize: Dimensions.fontSizeSmall),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ]),
                      ),
                    ),
                  ]),

                  if(rideController.pickupNoteText.isNotEmpty)...[
                    Divider(height: Dimensions.paddingSizeLarge, color: Theme.of(context).hintColor.withValues(alpha: 0.3)),

                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${'pickup_note'.tr}: ', style: textRegular.copyWith(color: Theme.of(context).colorScheme.inverseSurface)),
                      Flexible(child: Text(
                        rideController.pickupNoteText,
                        style: textRegular,
                      )),
                    ]),
                  ],
                  const SizedBox(height: Dimensions.paddingSizeDefault),
                ]),
              ),
            ],
          ]),
        ),

        const SizedBox(height: Dimensions.paddingSizeDefault),
      ]);
    });
  }
}
