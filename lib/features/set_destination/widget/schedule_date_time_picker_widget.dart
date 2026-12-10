import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/set_destination/widget/time_picker_spinner.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/ride_controller_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class ScheduleDateTimePickerWidget extends StatefulWidget {
  final bool fromSetDestinationScreen;
  final String? tripId;
  const ScheduleDateTimePickerWidget({super.key, this.fromSetDestinationScreen = false, this.tripId});

  @override
  State<ScheduleDateTimePickerWidget> createState() => _ScheduleDateTimePickerWidgetState();
}

class _ScheduleDateTimePickerWidgetState extends State<ScheduleDateTimePickerWidget> {
  bool showDatePicker = true;
  bool canUpdate = true;
  @override
  void initState() {
    if(widget.tripId != null){
     final RideController rideController = Get.find<RideController>();
     // TripDetailsScreen loads the trip into viewedTripDetails; tripDetails is the active trip.
     final TripDetails? trip = rideController.viewedTripDetails?.id == widget.tripId
         ? rideController.viewedTripDetails : rideController.tripDetails;
     final DateTime? scheduledAt = DateTime.tryParse(trip?.scheduledAt ?? '');
     if(scheduledAt != null) {
       rideController.setScheduleTripTime(scheduledAt);
       rideController.setScheduleTripDate(trip?.scheduledAt ?? '');
     }else {
       // Unknown time: fall back to the earliest bookable time (RideControllerHelper defaults).
       rideController.scheduleTripTime = null;
       rideController.scheduleTripDate = null;
     }
    }
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(Dimensions.paddingSizeLarge), topRight: Radius.circular(Dimensions.paddingSizeLarge))
      ),
      child: Column(mainAxisSize: MainAxisSize.min, spacing: Dimensions.paddingSizeSmall, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          showDatePicker ?
          const SizedBox() :
          IconTapTarget(semanticLabel: 'back'.tr,
            onTap: (){
              showDatePicker = true;
              canUpdate = true;
              setState(() {});
            },
            child: Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
              child: Icon(Icons.arrow_back_outlined, size: 18),
            ),
          ),

          Container(
            decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)
            ),
            height: Dimensions.paddingSizeExtraSmall, width: 30,
          ),

          IconTapTarget(semanticLabel: 'close'.tr,
            onTap: ()=> Get.back(),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).hintColor.withValues(alpha:0.2),
                borderRadius: BorderRadius.circular(50),
              ),
              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),

              child: AppImage(Images.crossIcon,height: 10,width: 10),
            ),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Text(showDatePicker ? 'select_pickup_date'.tr : 'select_pickup_time'.tr, style: textSemiBold),

        showDatePicker ?
        Container(
            padding: const EdgeInsetsDirectional.only(top: Dimensions.paddingSizeSmall, start: Dimensions.paddingSizeSmall, end: Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).hintColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
            ),
            child:SfDateRangePicker(
              backgroundColor: Colors.transparent,
              showNavigationArrow: true,
              onSelectionChanged: (DateRangePickerSelectionChangedArgs args){
                if(args.value != null){
                   Get.find<RideController>().setScheduleTripDate(DateFormat('yyyy-MM-dd').format(args.value));
                }
              },
              initialSelectedDate: RideControllerHelper.dateFormatToShow(Get.find<RideController>().scheduleTripDate),
              maxDate: DateTime.now().add(Duration(seconds: (Get.find<ConfigController>().config?.advanceScheduleBookTime ?? 0) + 1)),
              minDate: DateTime.now().add(Duration(seconds: Get.find<ConfigController>().config?.minimumScheduleBookTime  ?? 0)),
              selectionMode: DateRangePickerSelectionMode.single,
              todayHighlightColor: Theme.of(context).primaryColor,
              selectionShape: DateRangePickerSelectionShape.circle,
              selectionTextStyle: textRegular.copyWith(color: AppColors.secondary),
              selectionColor: Theme.of(context).primaryColor,
              headerHeight: 50,
              toggleDaySelection: true,
              enablePastDates: false,
              headerStyle: DateRangePickerHeaderStyle(
                backgroundColor: Colors.transparent,
                textAlign: TextAlign.center,
                textStyle: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge,
                  color: Theme.of(context).textTheme.bodyLarge!.color!,
                ),
              ),
              monthViewSettings: const DateRangePickerMonthViewSettings(
                dayFormat: 'EE',
                viewHeaderHeight: 40,
                firstDayOfWeek: 1,
                numberOfWeeksInView: 6,
              ),
              monthCellStyle: DateRangePickerMonthCellStyle(
                  todayTextStyle: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge!.color!
                  ),
                  disabledDatesDecoration: BoxDecoration(
                      color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle
                  ),
                  cellDecoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    shape: BoxShape.circle,
                  ),
                  todayCellDecoration: BoxDecoration(
                      border: Border.all(color: Theme.of(context).primaryColor),
                      shape: BoxShape.circle
                  )
              ),

            )
        ) :
        Container(
          decoration: BoxDecoration(
            color:  Theme.of(context).hintColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: TimePickerSpinner(
            is24HourMode: false,
            normalTextStyle: textRegular.copyWith(color: Theme.of(context).hintColor,fontSize: Dimensions.fontSizeSmall),
            highlightedTextStyle: textMedium.copyWith(
              fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyMedium!.color,
            ),
            alignment: Alignment.topCenter,
            time: RideControllerHelper.timeFormatToShow(Get.find<RideController>().scheduleTripTime),
            isForce2Digits: true,
            itemHeight: Get.height * 0.06,
            itemWidth: Get.width * 0.2,
            onTimeChange: (time) {
               Get.find<RideController>().setScheduleTripTime(time);
               _checkScheduleTripCapable(true);
            },
            scrollOff: (value){
              _checkScheduleTripCapable(value);
            },
          ),
        ),

        GetBuilder<RideController>(builder: (rideController){
          return rideController.isStatusUpdating ?
          CircularProgressIndicator(color: Theme.of(context).primaryColor) :
            ButtonWidget(
            buttonText: showDatePicker ? 'next'.tr : widget.tripId != null ? 'update'.tr : 'save'.tr,
            onPressed: canUpdate ? (){
              if(showDatePicker){
                showDatePicker = false;
                _checkScheduleTripCapable(true);
              }else{
                if(widget.tripId != null){
                  rideController.updateScheduleTripTimeDate(widget.tripId).then((value){
                    Get.back();
                  });
                }else{
                  Get.back();
                  rideController.setRideType(RideType.scheduled, isUpdate: true);
                  if(!widget.fromSetDestinationScreen){
                    rideController.getEstimatedFare(false);
                  }
                }
              }

            } : null,
          );
        }),
        const SizedBox(height: Dimensions.paddingSizeSmall)

      ]),
    );
  }

  void  _checkScheduleTripCapable(bool canSave){
    DateTime scheduleDate = RideControllerHelper.dateFormatToShow(Get.find<RideController>().scheduleTripDate);
    DateTime scheduleTime = RideControllerHelper.timeFormatToShow(Get.find<RideController>().scheduleTripTime);

    DateTime finalDateTime = DateTime(scheduleDate.year,scheduleDate.month,scheduleDate.day,scheduleTime.hour,scheduleTime.minute,scheduleTime.second);

    int timeDifference = finalDateTime.difference(DateTime.now()).inSeconds;

    if((timeDifference >= (Get.find<ConfigController>().config?.minimumScheduleBookTime ?? 0) && canSave && (timeDifference < (Get.find<ConfigController>().config?.advanceScheduleBookTime ?? 0)))){
      setState(() {
        canUpdate = true;
      });
    }else{
      setState(() {
        canUpdate = false;
      });
    }
  }
}
