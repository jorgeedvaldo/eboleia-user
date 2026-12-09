import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/refund_status_enum.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';

class TripDetailsHelper{

  static bool isShowSafetyFeature(TripDetails tripDetails){
    if(tripDetails.rideCompleteTime != null){
      int time = DateTime.now().difference(DateConverter.dateTimeStringToDate(tripDetails.rideCompleteTime!)).inSeconds;
      int activeTime = (Get.find<ConfigController>().config?.afterTripCompleteSafetyFeatureSetTime ?? 0);
      return (Get.find<ConfigController>().config?.afterTripCompleteSafetyFeatureActiveStatus ?? false) && tripDetails.currentStatus ==  "completed" &&
          tripDetails.type != "parcel" && activeTime > time && tripDetails.customerSafetyAlert == null ? true : false;
    }else{
      return false;
    }
  }

  static bool isShowRefundRequestButton(TripDetails? tripDetails){
    return (Get.find<ConfigController>().config?.parcelRefundStatus ?? false) &&
        isRefundTimeValid(tripDetails?.parcelCompleteTime ?? '2000-09-21 14:42:07') &&
        tripDetails?.type == 'parcel' && tripDetails?.currentStatus == 'completed' &&
        tripDetails?.parcelRefund == null;
  }

  static bool isRefundTimeValid(String stringDateTime){
    int time = Get.find<ConfigController>().config?.parcelRefundValidityType == 'hour' ?
    DateTime.now().difference(DateConverter.dateTimeStringToDate(stringDateTime)).inHours :
    DateTime.now().difference(DateConverter.dateTimeStringToDate(stringDateTime)).inDays;

    return time > (Get.find<ConfigController>().config?.parcelRefundValidity ?? 0) ? false : true;
  }

  static bool isReviewButtonShow(TripDetails? tripDetails){
    return (Get.find<ConfigController>().config?.reviewStatus ?? false) &&
        ! (tripDetails?.isReviewed ?? false) &&
        tripDetails?.driver != null &&
        tripDetails?.paymentStatus == 'paid' &&
        _checkRefundStatus(tripDetails?.parcelRefund?.status);
  }


  static bool _checkRefundStatus(RefundStatus? refundStatus){
    return refundStatus == RefundStatus.pending ?
    false :
    refundStatus == RefundStatus.approved ?
    false :
    true;
  }

}