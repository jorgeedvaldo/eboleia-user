import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/domain/models/parcel_estimated_fare_model.dart';
import 'package:ride_sharing_user_app/features/refund_request/controllers/refund_request_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/bidding_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/estimated_fare_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/final_fare_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/nearest_driver_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/ride_list_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/services/ride_service_interface.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/live_trip_notification_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/helper/ride_controller_helper.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/payment/controllers/payment_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

enum RideState{initial, riseFare, findingRider, outForPickup, afterAcceptRider, otpSent, ongoingRide, completeRide}
enum RideType{regular, scheduled, shared}


class RideController extends GetxController implements GetxService {
  final RideServiceInterface rideServiceInterface;
  RideController({required this.rideServiceInterface});

  RideState currentRideState = RideState.initial;
  TripDetails? _tripDetails;
  TripDetails? get tripDetails => _tripDetails;
  set tripDetails(TripDetails? value) {
    _tripDetails = value;
    if(value == null) {
      LiveTripNotificationHelper.dispose();
    }
  }
  TripDetails? rideDetails;

  /// The trip shown on TripDetailsScreen (history, schedule, refund, review). Kept separate from
  /// [tripDetails] (the active trip) so opening a past trip never overwrites or clears the live one.
  TripDetails? viewedTripDetails;
  /// True when the last [getViewedTripDetails] failed and there is nothing to show, so
  /// TripDetailsScreen shows a Retry state instead of an endless loader.
  bool detailsError = false;
  double currentFarePrice = 0;
  int rideCategoryIndex = 0;

  /// Loader for [getRideDetails].
  bool isDetailsLoading = false;
  /// Loader for trip status changes: cancel, parcel returned, schedule edit.
  bool isStatusUpdating = false;
  /// Loader for the bidding list and bid accept / ignore.
  bool isBiddingLoading = false;
  /// Loader for the remaining calls (fare, route, running list).
  bool _isLoading = false;
  /// True while any ride request is in flight. Kept for existing consumers; prefer the specific flags.
  bool get isLoading => _isLoading || isDetailsLoading || isStatusUpdating || isBiddingLoading;
  bool isConvertToRegularLoading = false;
  String estimatedDistance = '0';
  String estimatedDuration = '0';
  double estimatedFare = 0;
  double actualFare = 0;
  List<FareModel> fareList = [];
  ParcelEstimatedFare? parcelEstimatedFare;
  String parcelFare = '0';
  String encodedPolyLine = '';
  bool loading = false;
  bool isEstimate = false;
  bool isSubmit = false;
  List<Nearest> nearestDriverList = [];
  FinalFare? finalFare;
  /// True while [getFinalFare] runs; PaymentScreen keeps "Pay now" disabled meanwhile.
  bool isFinalFareLoading = false;
  List<Bidding> biddingList = [];
  List<RemainingDistanceModel> remainingDistanceModel = [];
  bool isCouponApplicable = false;
  double discountFare = 0;
  double discountAmount = 0;
  double regularRideFare = 0;
  List<String>? _thumbnailPaths;
  List<String>? get thumbnailPaths => _thumbnailPaths;
  JustTheController justTheController = JustTheController();
  RideType _rideType = RideType.regular;
  String _pickupNote = '';
  String get pickupNoteText => _pickupNote;
  RideType get rideType => _rideType;
  String? scheduleTripDate;
  DateTime? scheduleTripTime;
  RideListModel? runningRideList;
  bool isInitialWidgetRoutesExpand = false;
  bool showIdentityMismatchOptions = false;
  List<String> identityMismatchReasons = [];

  /// Number of TripDetailsScreens currently mounted (see [enterTripDetailsView]).
  int _tripDetailsViewCount = 0;

  /// The trip that trip-scoped actions (safety alert, payment refresh) act on. While a TripDetailsScreen
  /// is open this is the trip it shows, as it was before [viewedTripDetails] existed; otherwise it is
  /// the active trip.
  TripDetails? get currentTripDetails => _tripDetailsViewCount > 0 && viewedTripDetails != null
      ? viewedTripDetails : tripDetails;

  void enterTripDetailsView() => _tripDetailsViewCount++;

  void exitTripDetailsView() {
    if(_tripDetailsViewCount > 0) {
      _tripDetailsViewCount--;
    }
  }

  bool isShowDriverArrivalTooltip = false;
  bool isShowDriverVerificationTooltip = false;

  TextEditingController inputFarePriceController = TextEditingController(text: '0.00');
  TextEditingController noteController = TextEditingController();
  final TextEditingController pickupNoteController = TextEditingController();
  bool isFemaleDriverSelected = false;

  void initData() {
    currentRideState = RideState.initial;
    tripDetails = null;
    _isLoading = false;
    isDetailsLoading = false;
    isStatusUpdating = false;
    isBiddingLoading = false;
    loading = false;
    encodedPolyLine = '';
    scheduleTripDate = null;
    scheduleTripTime = null;
    _pickupNote = '';
    pickupNoteController.clear();
    isFemaleDriverSelected = false;
  }

  void updateRideCurrentState(RideState newState) {
    currentRideState = newState;
    if(!_isFindingRider) {
      stopFindingRiderTimers();
    }
    update();
  }


  Future<void> setBidingAmount(String balance) async{
    if(balance.isNotEmpty){
      actualFare = double.parse(balance);
      parcelFare = balance;
    }
    update();
  }

  String categoryId = '';
  String selectedCategoryId = '';
  FareModel? selectedType;
  void setRideCategoryIndex(int newIndex){
    rideCategoryIndex = newIndex;
    categoryId = Get.find<CategoryController>().tripWiseCategoryList![rideCategoryIndex].id!;

    Get.find<CategoryController>().setCouponFilterIndex(categoryId);

    if(fareList.isNotEmpty){
      for(int i = 0; i< fareList.length; i++){
        if(fareList[i].vehicleCategoryId == categoryId){
          selectedType =  fareList[i];
          break;
        }
      }

      estimatedDistance = selectedType!.estimatedDistance!;
      estimatedDuration = selectedType!.estimatedDuration!;
      selectedCategoryId = selectedType!.vehicleCategoryId!;
      encodedPolyLine = selectedType!.polyline!;
      estimatedFare = (((selectedType?.extraFareFee ?? 0) > 0) || ((selectedType?.surgeMultiplier ?? 0) >0)) ? selectedType?.extraEstimatedFare ?? 0 : selectedType?.estimatedFare ?? 0;
      currentFarePrice = estimatedFare;
      actualFare = estimatedFare;
      regularRideFare = (((selectedType?.extraFareFee ?? 0) > 0) || ((selectedType?.surgeMultiplier ?? 0) >0)) ? selectedType?.extraRegularRideFare ?? 0 : selectedType?.regularRideFare ?? 0;
      isCouponApplicable = selectedType!.couponApplicable!;
      discountFare = (((selectedType?.extraFareFee ?? 0) > 0) || ((selectedType?.surgeMultiplier ?? 0) >0)) ? selectedType?.extraDiscountFare ?? 0 : selectedType?.discountFare ?? 0;
      discountAmount = (((selectedType?.extraFareFee ?? 0) > 0) || ((selectedType?.surgeMultiplier ?? 0) >0)) ? selectedType?.extraDiscountAmount ?? 0 : selectedType?.discountAmount ?? 0;
      Get.find<MapController>().getPolyline();
    }

    update();
  }

  void resetControllerValue(){
    currentRideState = RideState.initial;
    rideCategoryIndex = 0;
    update();
  }

  void clearRideDetails(){
    tripDetails = null;
    rideDetails = null;
    update();
  }

  @override
  onInit(){
    if(tripDetails != null && Get.find<AuthController>().getUserToken() != ''){
      startLocationRecord();
    }else{
      stopLocationRecord();
    }
    super.onInit();
  }

  /// Pickup and drop-off closer than this are treated as the same place.
  static const double _samePlaceMeters = 15;

  /// Fails the estimate without (or after) a server call: the sheet shows [message] with a retry
  /// instead of an empty fare (U-R10).
  Response _estimateFailed(String message, {bool notify = true}) {
    loading = false;
    isEstimate = false;
    update();
    if(notify) {
      showCustomSnackBar(message);
    }
    return Response(statusCode: 422, statusText: message);
  }

  Future<Response> getEstimatedFare(bool parcel) async {
    LocationController locController = Get.find<LocationController>();
    ParcelController parcelController = Get.find<ParcelController>();
    final Address? fromPosition = parcel ? locController.parcelSenderAddress : locController.fromAddress;
    final Address? toPosition = parcel ? locController.parcelReceiverAddress : locController.toAddress;
    if(fromPosition?.latitude == null || fromPosition?.longitude == null) {
      return _estimateFailed('pickup_location_is_required'.tr);
    }
    if(toPosition?.latitude == null || toPosition?.longitude == null) {
      return _estimateFailed('destination_location_is_required'.tr);
    }
    // Same point (or a few metres apart): no trip to price, so don't ask the server.
    if(Geolocator.distanceBetween(fromPosition!.latitude!, fromPosition.longitude!, toPosition!.latitude!, toPosition.longitude!) < _samePlaceMeters) {
      return _estimateFailed('pickup_and_drop_off_are_the_same_place'.tr);
    }

    loading = true;
    isEstimate = true;
    update();
    parcelEstimatedFare = null;
    DateTime scheduleDate = RideControllerHelper.dateFormatToShow(scheduleTripDate);
    DateTime scheduleTime = RideControllerHelper.timeFormatToShow(scheduleTripTime);

    DateTime scheduledTime = DateTime(scheduleDate.year,scheduleDate.month,scheduleDate.day,scheduleTime.hour,scheduleTime.minute,scheduleTime.second);

    final Response response = await rideServiceInterface.getEstimatedFare(
      pickupLatLng: LatLng(fromPosition.latitude!, fromPosition.longitude!),
      destinationLatLng: LatLng(toPosition.latitude!, toPosition.longitude!),
      currentLatLng: LatLng(locController.initialPosition.latitude, locController.initialPosition.longitude),
      type: parcel ? 'parcel' : 'ride_request',
      rideRequestType: parcel ? null : _rideType.name,
      pickupAddress : parcel ? parcelController.senderAddressController.text
          : fromPosition.address.toString(),
      destinationAddress: parcel ? parcelController.receiverAddressController.text
          : toPosition.address ?? '',
      extraOne: locController.extraOneRoute,
      extraTwo: locController.extraTwoRoute,
      extraOneLatLng: locController.extraRouteAddress != null ? LatLng(
        locController.extraRouteAddress!.latitude!, locController.extraRouteAddress!.longitude!,
      ) : null,
      extraTwoLatLng: locController.extraRouteTwoAddress != null ? LatLng(
        locController.extraRouteTwoAddress!.latitude!, locController.extraRouteTwoAddress!.longitude!,
      ) : null,
      parcelWeight: Get.find<ParcelController>().parcelWeightController.text,
      parcelCategoryId: parcel ? parcelController.parcelCategoryList![parcelController.selectedParcelCategory].id : '',
      scheduledAt: _rideType == RideType.scheduled ? scheduledTime.toString() : '',
    );

    if(response.statusCode == 200) {
      // A 200 without a usable fare is a failure too; it used to leave the sheet empty.
      try {
        if(parcel) {
          final ParcelEstimatedFare estimate = ParcelEstimatedFare.fromJson(response.body);
          if(estimate.data?.estimatedFare == null) {
            return _estimateFailed('could_not_get_a_price'.tr);
          }
          parcelEstimatedFare = estimate;
          encodedPolyLine = estimate.data!.encodedPolyline ?? '';
          parcelFare = estimate.data!.estimatedFare!.toString();
        }else{
          final List<FareModel> fares = EstimatedFareModel.fromJson(response.body).data ?? [];
          if(fares.isEmpty) {
            return _estimateFailed('could_not_get_a_price'.tr);
          }
          fareList = [];
          fareList.addAll(fares);
          setRideCategoryIndex(rideCategoryIndex < fareList.length ? rideCategoryIndex : 0);
          if(fareList[rideCategoryIndex].polyline == null){
            showCustomSnackBar('road_not_found'.tr,isError: true);
          }
        }
      } catch (_) {
        return _estimateFailed('could_not_get_a_price'.tr);
      }
      loading = false;
      isEstimate = false;
    }else{
      loading = false;
      isEstimate = false;
      if(response.statusCode == 403 && !parcel) {
        tripDetails = null;
        rideDetails = null;
      }
    }

    update();
    // After the reset and update(), so a throwing checkApi can't leave the loader stuck.
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<Response> submitRideRequest(String note, bool parcel, {String categoryId = ''}) async {
    initCountingTimeStates();
    isSubmit = true;
    update();

    LocationController locController = Get.find<LocationController>();
    Address pickUpPosition = parcel ? locController.parcelSenderAddress! : tripDetails == null ? locController.fromAddress! : Address();
    Address destinationPosition = parcel ? locController.parcelReceiverAddress! : tripDetails == null ? locController.toAddress! : Address();

    DateTime scheduleDate = RideControllerHelper.dateFormatToShow(scheduleTripDate);
    DateTime scheduleTime = RideControllerHelper.timeFormatToShow(scheduleTripTime);

    DateTime scheduledTime = DateTime(scheduleDate.year,scheduleDate.month,scheduleDate.day,scheduleTime.hour,scheduleTime.minute,scheduleTime.second);

    Response response = await rideServiceInterface.submitRideRequest(
      pickupLat: pickUpPosition.latitude.toString(),
      pickupLng: pickUpPosition.longitude.toString(),
      destinationLat: destinationPosition.latitude.toString(),
      destinationLng: destinationPosition.longitude.toString(),
      customerCurrentLat: locController.initialPosition.latitude.toString(),
      customerCurrentLng: locController.initialPosition.longitude.toString(),
      type: parcel ? 'parcel' : 'ride_request',
      rideRequestType: parcel ? 'regular' : _rideType.name,
      pickupAddress: parcel ? Get.find<ParcelController>().senderAddressController.text
          : tripDetails == null ? locController.fromAddress!.address.toString() : tripDetails!.pickupAddress!,
      destinationAddress: parcel ? Get.find<ParcelController>().receiverAddressController.text
          : locController.toAddress?.address ?? tripDetails!.destinationAddress! ,
      vehicleCategoryId: parcel ? categoryId : selectedCategoryId,
      estimatedDistance: parcel ? parcelEstimatedFare!.data!.estimatedDistance!.toString() : estimatedDistance,
      estimatedTime: parcel ? parcelEstimatedFare!.data!.estimatedDuration!.replaceFirst('min', '') : estimatedDuration,
      estimatedFare: parcel ? parcelFare : estimatedFare.toString(),
      actualFare: parcel ? parcelFare : estimatedFare != actualFare ? actualFare.toString() : estimatedFare.toString(),
      bid:parcel ? false : estimatedFare != actualFare,
      note: note,
      paymentMethod: Get.find<PaymentController>().paymentTypeList[Get.find<PaymentController>().paymentTypeIndex],
      encodedPolyline: parcel ? encodedPolyLine : fareList.isNotEmpty ? fareList[rideCategoryIndex].polyline! : '',
      middleAddress: [locController.extraRouteAddress?.address ?? '', locController.extraRouteTwoAddress?.address ?? ''],
      entrance: locController.entranceController.text.toString(),
      extraOne: locController.extraOneRoute,
      extraTwo: locController.extraTwoRoute,
      extraLatOne: locController.extraRouteAddress != null ? locController.extraRouteAddress!.latitude.toString() : '',
      extraLngOne: locController.extraRouteAddress != null ? locController.extraRouteAddress!.longitude.toString() : '',
      extraLatTwo: locController.extraRouteTwoAddress != null ? locController.extraRouteTwoAddress!.latitude.toString() : '',
      extraLngTwo: locController.extraRouteTwoAddress != null ? locController.extraRouteTwoAddress!.longitude.toString() : '',
      areaId: parcel ? '' : fareList.isNotEmpty ? fareList[rideCategoryIndex].areaId ?? '' : '',
      senderName: Get.find<ParcelController>().senderNameController.text,
      senderPhone: Get.find<ParcelController>().getSenderContactNumber,
      senderAddress: Get.find<ParcelController>().senderAddressController.text,
      receiverName: Get.find<ParcelController>().receiverNameController.text,
      receiverPhone: Get.find<ParcelController>().getReceiverContactNumber,
      receiverAddress: Get.find<ParcelController>().receiverAddressController.text,
      parcelCategoryId: parcel ? Get.find<ParcelController>().parcelCategoryList![Get.find<ParcelController>().selectedParcelCategory].id : '',
      payer: Get.find<ParcelController>().payReceiver?'receiver':"sender",
      weight: Get.find<ParcelController>().parcelWeightController.text,
      tripRequestId: parcel ? null : tripDetails?.id,
      returnFee: parcel ? parcelEstimatedFare?.data?.returnFee : 0,
      cancellationFee: parcel ? parcelEstimatedFare?.data?.cancellationFee : 0,
      extraEstimatedFare: parcel ? (parcelEstimatedFare?.data?.extraEstimatedFare ?? 0) : (selectedType?.extraEstimatedFare ?? 0),
      extraDiscountFare: parcel ? (parcelEstimatedFare?.data?.extraDiscountFare ?? 0) : (selectedType?.extraDiscountFare ?? 0),
      extraDiscountAmount: parcel ? (parcelEstimatedFare?.data?.extraDiscountAmount ?? 0) : (selectedType?.extraDiscountAmount ?? 0),
      extraReturnFee: parcel ? (parcelEstimatedFare?.data?.extraReturnFee ?? 0) : (selectedType?.extraReturnFee ?? 0),
      extraCancellationFee: parcel ? (parcelEstimatedFare?.data?.extraCancellationFee ?? 0) : (selectedType?.extraCancellationFee ?? 0),
      extraFareAmount: parcel ? (parcelEstimatedFare?.data?.extraFareAmount ?? 0) : (selectedType?.extraFareAmount ?? 0),
      extraFareFee: parcel ? (parcelEstimatedFare?.data?.extraFareFee ?? 0) : (selectedType?.extraFareFee ?? 0),
      zoneId: parcel ? parcelEstimatedFare?.data?.zoneId ?? '' : selectedType?.zoneId ,
      scheduledAt: _rideType == RideType.scheduled ? scheduledTime.toString() : '',
      surgeMultiplier: parcel ? parcelEstimatedFare?.data?.surgeMultiplier : selectedType?.surgeMultiplier,
      pickupNote: _pickupNote,
      isFemaleDriverRequired : parcel ? null : isFemaleDriverSelected,
    );

    if(response.statusCode == 200 && response.body['data'] != null) {
      biddingList = [];
      tripDetails = TripDetailsModel.fromJson(response.body).data!;
      tripDetails!.id = response.body['data']['id'];
      encodedPolyLine = tripDetails!.encodedPolyline!;
      if(encodedPolyLine != '' && encodedPolyLine.isNotEmpty) {

      //  Get.find<MapController>().getPolyline();

      }
      Get.find<ParcelController>().receiverNameController.clear();
      Get.find<ParcelController>().receiverContactController.clear();
      Get.find<ParcelController>().receiverAddressController.clear();
      Get.find<ParcelController>().onChangeReceiverCountryCode(null);
      Get.find<ParcelController>().onChangeSenderCountryCode(null);
      Get.find<ParcelController>().parcelWeightController.clear();
      PusherHelper().pusherDriverStatus(response.body['data']['booking_id']);
      isSubmit = false;
      noteController.clear();
      pickupNoteController.clear();
      _pickupNote = '';
    }else{
      isSubmit = false;
      if(response.statusCode == 403) {
        tripDetails = null;
        rideDetails = null;
      }
    }
    actualFare = 0;
    _isLoading = false;
    update();
    if(!(response.statusCode == 200 && response.body['data'] != null)) {
      ApiChecker.checkApi(response);
    }

    return response;
  }

  void clearExtraRoute(){
    Get.find<LocationController>().extraOneRoute = false;
    Get.find<LocationController>().extraTwoRoute = false;
    Get.find<LocationController>().extraRouteAddress = null;
    Get.find<LocationController>().extraRouteTwoAddress = null;
  }

  /// Loads the active trip. [tripDetails] is replaced only on a successful response and is never
  /// cleared before the request, so the bottom sheet, live notification and polling keep running.
  Future<Response> getRideDetails(String tripId,{bool isUpdate = true}) async {
    isDetailsLoading = true;
    if(isUpdate){
      update();
    }

    Response response = await rideServiceInterface.getRideDetails(tripId);
    final TripDetails? trip = response.statusCode == 200 && response.body is Map
        ? TripDetailsModel.fromJson(response.body).data : null;
    if (trip != null) {
      Get.find<MapController>().notifyMapController();
      tripDetails = trip;
      estimatedDistance = trip.estimatedDistance?.toString() ?? '0';
      encodedPolyLine = trip.encodedPolyline ?? '';

      _syncViewedTrip(trip);
    }
    isDetailsLoading = false;
    update();
    return response;
  }

  /// Opens [tripId] on TripDetailsScreen without touching the active [tripDetails].
  /// When [useLoadedTrip] is true and the active trip is the same one, it is shown without a refetch.
  Future<void> getViewedTripDetails(String tripId, {bool useLoadedTrip = false, bool isUpdate = false}) async {
    detailsError = false;
    if(useLoadedTrip && tripDetails?.id == tripId) {
      viewedTripDetails = tripDetails;
      _loadRefundThumbnails(tripDetails!);
      if(isUpdate) {
        update();
      }
      return;
    }

    if(viewedTripDetails?.id != tripId) {
      viewedTripDetails = null;
      _thumbnailPaths = null;
      if(isUpdate) {
        update();
      }
    }

    Response response = await rideServiceInterface.getRideDetails(tripId);
    final TripDetails? trip = response.statusCode == 200 && response.body is Map
        ? TripDetailsModel.fromJson(response.body).data : null;
    if(trip != null) {
      viewedTripDetails = trip;
      _loadRefundThumbnails(trip);
    }else if(viewedTripDetails?.id != tripId) {
      detailsError = true;
    }
    update();
    if(trip == null && response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
  }

  /// Keeps TripDetailsScreen current when the trip it shows is refreshed through the active-trip calls.
  void _syncViewedTrip(TripDetails trip) {
    if(viewedTripDetails?.id == trip.id) {
      viewedTripDetails = trip;
      _loadRefundThumbnails(trip);
    }
  }

  void _loadRefundThumbnails(TripDetails trip) {
    final List<Attachments> attachments = trip.parcelRefund?.attachments ?? [];
    _thumbnailPaths = List.filled(attachments.length, '');

    for(int index = 0; index < attachments.length; index++) {
      final String file = attachments[index].file ?? '';
      if(file.contains('.mp4')) {
        Get.find<RefundRequestController>().generateThumbnail(file).then((String? path) {
          if(viewedTripDetails?.id == trip.id && (_thumbnailPaths?.length ?? 0) > index) {
            _thumbnailPaths![index] = path ?? '';
            update();
          }
        });
      }
    }
  }

  bool runningTrip = false;

  Future<Response> getCurrentRegularRide() async {
    Response response = await rideServiceInterface.getCurrentRegularRide();
    if (response.statusCode == 200 && response.body['data'] != null) {
      rideDetails = TripDetailsModel.fromJson(response.body).data!;
      estimatedDistance = rideDetails!.estimatedDistance!.toString();
      encodedPolyLine = rideDetails!.encodedPolyline ?? '';
    }else if(response.statusCode == 403){
      rideDetails = null;
    }
    update();
    return response;
  }

  Future<Response> remainingDistance(String requestID,{bool mapBound = false}) async {
    _isLoading = true;
    _lastRouteFetchAt = DateTime.now();

    // The line drawn for this trip in this status is not resent while unchanged (polyline_hash).
    // A new trip, a status change or a map reset draws a new line, so its hash is not sent.
    final MapController mapController = Get.find<MapController>();
    final String routeKey = '$requestID:${tripDetails?.id == requestID ? tripDetails?.currentStatus : null}';
    Response response = await rideServiceInterface.remainDistance(requestID,
      knownPolylineHash: mapController.knownDriverRouteHash(routeKey),
    );
    if (response.statusCode == 200 && response.body is List && (response.body as List).isNotEmpty) {
      final dynamic route = response.body[0];
      final String? encodedPolyline = route is Map ? route['encoded_polyline']?.toString() : null;
      final bool isLineUnchanged = route is Map && encodedPolyline == null && route['polyline_changed'] == false;
      String? keptPolyline;
      if(isLineUnchanged) {
        keptPolyline = mapController.keepDriverRoute(routeKey, mapBound: mapBound);
        if(keptPolyline == null) {
          // The line was removed while this call ran: fetch it in full on the next poll tick.
          _lastRouteFetchAt = null;
        }
      } else {
        mapController.getDriverToPickupOrDestinationPolyline(encodedPolyline, mapBound: mapBound,
          polylineHash: route is Map ? route['polyline_hash']?.toString() : null, routeKey: routeKey,
        );
      }
      remainingDistanceModel = [];
      for(var distance in response.body) {
        remainingDistanceModel.add(RemainingDistanceModel.fromJson(distance));
      }
      if(isLineUnchanged) {
        remainingDistanceModel[0].encodedPolyline ??= keptPolyline;
      }

      _applyArrivalState();

      if(tripDetails != null && remainingDistanceModel.isNotEmpty) {
        LiveTripNotificationHelper.showOrUpdate(trip: tripDetails!, distance: remainingDistanceModel[0]);
      }
    }
    _isLoading = false;
    update();
    return response;
  }

  /// The driver reached the end of the live route (pickup, or the parcel's pickup): show the OTP state.
  void _applyArrivalState() {
    if(Get.find<MapController>().isInside && tripDetails != null && currentRideState == RideState.outForPickup) {
      currentRideState = RideState.otpSent;
    }
    if(Get.find<MapController>().isInside && Get.find<ParcelController>().currentParcelState == ParcelDeliveryState.acceptRider){
      Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.otpSent);
    }
  }

  /// A driver position pushed on the active trip's channel (driver-location-updated). Moves the car
  /// right away; get-routes keeps drawing the line and the ETA on its slower poll.
  void onDriverLiveLocation(LatLng position, {double? heading, double? speed, DateTime? recordedAt}) {
    final TripDetails? trip = tripDetails;
    final String? status = trip?.currentStatus;
    if(trip?.id == null || !(status == AppConstants.accepted || status == AppConstants.outForPickup || status == AppConstants.ongoing)) {
      return;
    }
    final bool applied = Get.find<MapController>().applyLiveDriverLocation(
      trip!.id!, position, heading: heading, speed: speed, recordedAt: recordedAt,
    );
    if(!applied) {
      return;
    }
    final RideState previousState = currentRideState;
    _applyArrivalState();
    if(previousState != currentRideState) {
      update();
    }
  }

  Future<Response> getBiddingList(String tripId, int offset) async {
    isBiddingLoading = true;

    Response response = await rideServiceInterface.biddingList(tripId, offset);
    if (response.statusCode == 200) {
      biddingList = [];
      biddingList.addAll(BiddingModel.fromJson(response.body).data ?? []);
    }
    isBiddingLoading = false;
    update();
    // After the reset and update(), so a throwing checkApi can't leave the loader stuck.
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<Response> ignoreBidding(String bidId,String tripId) async {
    isBiddingLoading = true;
    update();
    Response response = await rideServiceInterface.ignoreBidding(bidId);
    if (response.statusCode == 200) {
     getBiddingList(tripId, 1).then((value){
       if(biddingList.isEmpty){
         Get.back();
       }
     });
    }else{
      getBiddingList(tripId, 1).then((value){
        if(biddingList.isEmpty){
          Get.back();
          Future.delayed(const Duration(milliseconds: 300)).then((value){
            ApiChecker.checkApi(response);
          });
        }
      });
    }
    isBiddingLoading = false;
    update();
    return response;
  }

  Future<Response> getNearestDriverList(String  lat, String lng) async {
    Response response = await rideServiceInterface.nearestDriverList(lat, lng);
    if (response.statusCode == 200) {
      nearestDriverList = [];
      nearestDriverList.addAll(NearestDriverModel.fromJson(response.body).data!);
      Get.find<MapController>().searchDeliveryMen();
    }
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  /// Shared-ride changes (a passenger joins, is picked up or cancels) change the driver's route,
  /// so redraw it right away instead of waiting for the next poll.
  void refreshRouteIfRideActive(String tripId) {
    final String? status = tripDetails?.currentStatus;
    if(status == AppConstants.outForPickup || status == AppConstants.ongoing) {
      remainingDistance(tripId, mapBound: true);
    }
  }

  /// Pusher, FCM and resume can all report the same trip event. Returns false when this
  /// (tripId, status) pair was already applied, so the caller skips navigation and side effects.
  String? _lastAppliedTripStatus;
  bool applyTripStatus(String? tripId, String status) {
    final String key = '$tripId:$status';
    if(key == _lastAppliedTripStatus) {
      return false;
    }
    _lastAppliedTripStatus = key;
    return true;
  }

  /// Undoes [applyTripStatus] for (tripId, status) when the transition it allowed failed,
  /// so the next Pusher/FCM/resume report of the same event can apply it again.
  void resetTripStatus(String? tripId, String status) {
    if(_lastAppliedTripStatus == '$tripId:$status') {
      _lastAppliedTripStatus = null;
    }
  }

  /// Forgets every applied trip status (logout / session reset).
  void resetTripStatusDedup() {
    _lastAppliedTripStatus = null;
  }

  Timer? _timer;
  DateTime? _locationRecordStartedAt;
  DateTime? _lastRouteFetchAt;
  /// The poll ticks every 5 s. While the socket is connected and delivering driver positions
  /// (driver-location-updated) the car moves from the socket, so get-routes (line + ETA) is only
  /// needed every [_routePollWhileLive]; otherwise every tick.
  static const Duration _routePollTick = Duration(seconds: 5);
  static const Duration _routePollWhileLive = Duration(seconds: 30);

  bool _isRouteFetchDue() {
    final bool isDriverLive = PusherHelper.isConnected
        && Get.find<MapController>().hasFreshLiveDriverPosition(tripDetails?.id);
    if(!isDriverLive || _lastRouteFetchAt == null) {
      return true;
    }
    return DateTime.now().difference(_lastRouteFetchAt!) >= _routePollWhileLive;
  }

  /// Single owner of the driver-route poll: every caller (MapScreen, Pusher, FCM, list taps) goes
  /// through here. A second call within 2 s while the poll is running is ignored, so back-to-back
  /// triggers (e.g. trip accepted + MapScreen.onMapCreated) don't fire duplicate get-routes requests.
  /// [force] skips that guard: MapScreen.onMapCreated clears the map, so it always needs the
  /// immediate fetch (and its camera fit) even right after another caller started the poll.
  void startLocationRecord({bool force = false}) {
    final DateTime now = DateTime.now();
    if(!force && (_timer?.isActive ?? false) && _locationRecordStartedAt != null
        && now.difference(_locationRecordStartedAt!) < const Duration(seconds: 2)) {
      return;
    }
    _locationRecordStartedAt = now;

    ///For First time call next call every 5 seconds.......
    if(Get.find<RideController>().tripDetails != null && Get.find<AuthController>().getUserToken() != ''){
      Get.find<RideController>().remainingDistance(Get.find<RideController>().tripDetails!.id!,mapBound: true);
    }else{
      _timer?.cancel();
    }
    _timer?.cancel();
    _timer = Timer.periodic(_routePollTick, (timer) {
      if(Get.find<RideController>().tripDetails != null && Get.find<AuthController>().getUserToken() != '' ){
        if(!_isRouteFetchDue()) {
          return;
        }
        if(Get.find<RideController>().tripDetails?.type == AppConstants.parcel && (Get.find<RideController>().tripDetails?.currentStatus == AppConstants.accepted || Get.find<RideController>().tripDetails?.currentStatus == AppConstants.ongoing)){
          Get.find<RideController>().remainingDistance(Get.find<RideController>().tripDetails!.id!);

        }else if((Get.find<RideController>().tripDetails?.type == 'ride_request' || Get.find<RideController>().tripDetails?.type == AppConstants.sharedRide || Get.find<RideController>().tripDetails?.type == AppConstants.scheduleRequest) && (Get.find<RideController>().tripDetails?.currentStatus == AppConstants.outForPickup || Get.find<RideController>().tripDetails?.currentStatus == AppConstants.ongoing)){
          Get.find<RideController>().remainingDistance(Get.find<RideController>().tripDetails!.id!);

        }
      }else if(Get.find<AuthController>().getUserToken() == ''){
        _timer?.cancel();
      }

    });
  }

  void stopLocationRecord() {
    _timer?.cancel();
    _locationRecordStartedAt = null;
    _lastRouteFetchAt = null;
    // Also called from onInit, possibly before MapController is registered.
    if(Get.isRegistered<MapController>()) {
      Get.find<MapController>().resetLiveDriverPosition();
    }
  }

  Future<Response> tripAcceptOrRejected(String tripId, String type, String driverId) async {
    isBiddingLoading = true;
    update();
    Response response = await rideServiceInterface.tripAcceptOrReject(tripId, type, driverId);
    if (response.statusCode == 200) {
      biddingList = [];
      showCustomSnackBar('trip_is_accepted'.tr, isError: false);
      Get.back();
      getRideDetails(tripId).then((value) {
        if(value.statusCode == 200){
          remainingDistance(tripDetails?.id ?? tripId,mapBound: true);
          updateRideCurrentState(RideState.otpSent);
          Get.find<MapController>().notifyMapController();
          Get.offAll(()=> const MapScreen(fromScreen: MapScreenType.ride));
        }
      });
    }else{
      getBiddingList(tripId, 1).then((value){
        if(biddingList.isEmpty){
          Get.back();
          Future.delayed(const Duration(milliseconds: 300)).then((value){
            ApiChecker.checkApi(response);
          });
        }
      });
    }
    isBiddingLoading = false;
    update();
    return response;
  }

  void clearBiddingList(){
    biddingList = [];
    update();
  }

  void toggleIdentityMismatchView(bool isShow){
    showIdentityMismatchOptions = isShow;
    identityMismatchReasons = [];
    update();
  }

  void toggleShowDriverNearByTooltip(bool action){
    isShowDriverArrivalTooltip = action;
    update();
  }

  void toggleShowDriverVerificationTooltip(bool action){
    isShowDriverVerificationTooltip = action;
    update();
  }

  void toggleIdentityMismatchReason(String reason){
    if(identityMismatchReasons.contains(reason)){
      identityMismatchReasons.remove(reason);
    }else{
      identityMismatchReasons.add(reason);
    }
    update();
  }

  Future<void> submitIdentityMismatchAndCancelTrip() async {
    Response response = await tripStatusUpdate(
      tripDetails!.id!, 'cancelled', 'ride_request_cancelled_successfully',
      '', identityMismatchReason: identityMismatchReasons
    );
    if(response.statusCode == 200){
      showIdentityMismatchOptions = false;
      identityMismatchReasons = [];
      Get.back();
      Get.find<BottomMenuController>().navigateToDashboard();
    }
  }

  Future<Response> tripStatusUpdate(String tripId, String status, String message, String cancellationCause, {List<String>? identityMismatchReason,  bool afterAccept = false}) async {
    isStatusUpdating = true;
    update();
    Response response = await rideServiceInterface.tripStatusUpdate(tripId, status, cancellationCause, identityMismatchReason: identityMismatchReason);
    if (response.statusCode == 200) {
      Get.find<TripController>().othersCancellationController.clear();
      Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
      if(status == AppConstants.cancelled && !afterAccept){
        tripDetails = null;
      }
      showCustomSnackBar(message.tr, isError: false);
    }
    isStatusUpdating = false;
    update();
    // After the reset and update(), so a throwing checkApi can't leave the loader stuck.
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<Response> getFinalFare(String tripId) async {
    // Cleared first so PaymentScreen never shows, or pays against, the previous trip's fare.
    finalFare = null;
    isFinalFareLoading = true;
    _isLoading = true;
    update();
    Response response = await rideServiceInterface.getFinalFare(tripId);
    if (response.statusCode == 200 ) {
      if(response.body['data'] != null){
        finalFare = FinalFareModel.fromJson(response.body).data!;
      }
    }
    isFinalFareLoading = false;
    _isLoading = false;
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  /// [getFinalFare] for a ride the driver may still be ending: final-fare answers HTTP 200 with
  /// no data ("Trip yet not completed") until the server has the ride as completed, so this retries
  /// every [interval], [attempts] times in all (about 10 s). Stops at the first error reply
  /// (already shown by [ApiChecker]). The fare is loaded when the result is 200 and [finalFare] is set.
  Future<Response> getFinalFareWhenCompleted(String tripId, {int attempts = 6, Duration interval = const Duration(seconds: 2)}) async {
    Response response = await getFinalFare(tripId);
    for(int i = 1; i < attempts && response.statusCode == 200 && finalFare == null; i++) {
      await Future.delayed(interval);
      response = await getFinalFare(tripId);
    }
    return response;
  }

  double? firstCount = 0;
  double? secondCount = 0;
  double? thirdCount = 0;
  int stateCount = 0;
  Timer? _findingStateAnimation;
  /// True while [countingTimeStates] is between its start and the timer it schedules, so a second
  /// caller (FindingRiderWidget.initState and AuthController.remainingFindingRideTime) can't start
  /// a second timer. A call made meanwhile is replayed once the running one finishes.
  bool _countingRunning = false;
  bool _countingRerun = false;
  /// Bumped by [stopFindingRiderTimers] so a run that was mid-delay doesn't schedule a new timer.
  int _countingGeneration = 0;
  /// Number of FindingRiderWidgets currently mounted (see [enterFindingRiderView]).
  int _findingRiderViewCount = 0;
  /// Status check while searching, in case both the Pusher and FCM "accepted" events are missed.
  Timer? _findingRiderStatusPoll;
  bool _isPollingFindingRider = false;
  static const Duration _findingRiderPollInterval = Duration(seconds: 15);

  bool get _isFindingRider => currentRideState == RideState.findingRider
      || Get.find<ParcelController>().currentParcelState == ParcelDeliveryState.findingRider;

  void enterFindingRiderView() {
    _findingRiderViewCount++;
    countingTimeStates();
  }

  /// Stops the finding-rider timers once the last FindingRiderWidget is gone.
  void exitFindingRiderView() {
    if(_findingRiderViewCount > 0) {
      _findingRiderViewCount--;
    }
    if(_findingRiderViewCount == 0) {
      stopFindingRiderTimers();
    }
  }

  /// Cancels the progress timer and the status poll. Called on dispose and whenever the ride or
  /// parcel state leaves findingRider.
  void stopFindingRiderTimers() {
    _findingStateAnimation?.cancel();
    _findingStateAnimation = null;
    _findingRiderStatusPoll?.cancel();
    _findingRiderStatusPoll = null;
    _countingRerun = false;
    _countingGeneration++;
  }

  void countingTimeStates() async{
    if(_countingRunning) {
      _countingRerun = true;
      return;
    }
    if(!_isFindingRider) {
      stopFindingRiderTimers();
      return;
    }
    _countingRunning = true;
    _findingStateAnimation?.cancel();
    _startFindingRiderStatusPoll();

    final int state = stateCount;
    final int generation = _countingGeneration;
    await Future.delayed(state == 0 ? const Duration(seconds: 1) : const Duration(milliseconds: 100));
    _countingRunning = false;
    if(generation != _countingGeneration) {
      return;
    }

    if(_countingRerun) {
      _countingRerun = false;
      countingTimeStates();
      return;
    }
    if(!_isFindingRider) {
      stopFindingRiderTimers();
      return;
    }

    _findingStateAnimation?.cancel();
    if(state == 0){
      firstCount = null;
      secondCount = 0;
      thirdCount = 0;
      update();

      _findingStateAnimation = Timer.periodic(const Duration(minutes: 1), (time){
        firstCount = 1;
        stateCount = 1;
        countingTimeStates();
      });

    }else if(state == 1){
      firstCount = 1;
      secondCount = null;
      thirdCount = 0;
      update();

      _findingStateAnimation = Timer.periodic(const Duration(minutes: 1), (time){
        secondCount = 1;
        stateCount = 2;
        countingTimeStates();
      });

    }else if(state == 2){
      firstCount = 1;
      secondCount = 1;
      thirdCount = null;
      update();

      _findingStateAnimation = Timer.periodic(const Duration(minutes: 3), (time){
        thirdCount = 1;
        stateCount = 3;
        update();
        _findingStateAnimation?.cancel();
      });

    }else {
      update();
    }
  }

  void _startFindingRiderStatusPoll() {
    if(_findingRiderStatusPoll?.isActive ?? false) {
      return;
    }
    _findingRiderStatusPoll = Timer.periodic(_findingRiderPollInterval, (_) => _checkFindingRiderStatus());
  }

  /// Reads the searching trip's status and, when it moved on, applies it the way the Pusher
  /// handlers do. [applyTripStatus] keeps it from repeating a transition Pusher/FCM already applied.
  Future<void> _checkFindingRiderStatus() async {
    final String? tripId = tripDetails?.id;
    if(!_isFindingRider || tripId == null || Get.find<AuthController>().getUserToken() == '') {
      stopFindingRiderTimers();
      return;
    }
    if(_isPollingFindingRider) {
      return;
    }
    _isPollingFindingRider = true;
    final Response response = await rideServiceInterface.getRideDetails(tripId);
    _isPollingFindingRider = false;

    if(response.statusCode != 200 || response.body is! Map || !_isFindingRider || tripDetails?.id != tripId) {
      return;
    }
    final TripDetails? trip = TripDetailsModel.fromJson(response.body).data;
    final String? status = trip?.currentStatus;

    if(status == AppConstants.accepted || status == AppConstants.outForPickup) {
      final String statusKey = status == AppConstants.outForPickup
          ? PusherHelper.statusOutForPickup : PusherHelper.statusAccepted;
      if(!applyTripStatus(tripId, statusKey)) return;
      stopFindingRiderTimers();
      final bool isParcel = trip?.type == AppConstants.parcel;
      final Response detailsResponse = await getRideDetails(tripId);
      if(detailsResponse.statusCode != 200) {
        // Let the next poll (or Pusher/FCM/resume) apply it again.
        resetTripStatus(tripId, statusKey);
        if(_isFindingRider) {
          _startFindingRiderStatusPoll();
        }
        return;
      }

      if(isParcel) {
        Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.acceptRider);
        startLocationRecord();
      }else {
        // MapScreen.onMapCreated starts tracking for outForPickup.
        updateRideCurrentState(RideState.outForPickup);
      }
      Get.find<MapController>().notifyMapController();
      Get.offAll(() => MapScreen(fromScreen: isParcel ? MapScreenType.parcel : MapScreenType.splash));

    }else if(status == AppConstants.cancelled) {
      if(!applyTripStatus(tripId, PusherHelper.statusCancelled)) return;
      stopFindingRiderTimers();
      stopLocationRecord();
      Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
      clearRideDetails();
      updateRideCurrentState(RideState.initial);
      Get.find<BottomMenuController>().navigateToDashboard();
    }
  }

  void initCountingTimeStates({bool isRestart = false}){
    if(isRestart){
      if(stateCount == 3){
        firstCount = 0;
        secondCount = 0;
        thirdCount = 0;
        stateCount = 0;
      }
      countingTimeStates();
    }else{
      firstCount = 0;
      secondCount = 0;
      thirdCount = 0;
      stateCount = 0;
    }
  }

  void resumeCountingTimeState(int duration){
     if(duration < 60){
       secondCount =0;
       thirdCount = 0;
       stateCount = 0;

     }else if(duration >60 && duration < 120){
       firstCount =1;
       thirdCount = 0;
       stateCount = 1;
     }else if (duration >120 && duration < 300){
       firstCount =1;
       secondCount = 1;
       stateCount = 2;

     }else{
       firstCount =1;
       secondCount = 1;
       thirdCount =1;
       stateCount = 3;
     }
     countingTimeStates();
  }

  Future<Response> parcelReturned(String tripId) async {
    isStatusUpdating = true;
    update();
    Response response = await rideServiceInterface.parcelReceived(tripId);
    if (response.statusCode == 200) {
      // Refresh the active trip only when it is this one; otherwise refresh just the viewed trip.
      if(tripDetails?.id == tripId) {
        getRideDetails(tripId);
      }else {
        getViewedTripDetails(tripId);
      }
      Get.find<ParcelController>().getRunningParcelList();
    }
    isStatusUpdating = false;
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  void showSafetyAlertTooltip(){
    justTheController.showTooltip();
  }

  void setRideType(RideType rideType, {bool isUpdate = false}){
    _rideType = rideType;
    if(isUpdate){
      update();
    }
  }

  void setScheduleTripDate(String date){
    scheduleTripDate = date;
  }

  void setScheduleTripTime(DateTime time){
    scheduleTripTime = time;
  }

  Future<Response> updateScheduleTripTimeDate(String? tripId) async {
    isStatusUpdating = true;
    update();
    DateTime scheduleDate = RideControllerHelper.dateFormatToShow(scheduleTripDate);
    DateTime scheduleTime = RideControllerHelper.timeFormatToShow(scheduleTripTime);

    DateTime scheduledTime = DateTime(scheduleDate.year,scheduleDate.month,scheduleDate.day,scheduleTime.hour,scheduleTime.minute,scheduleTime.second);

    Response response = await rideServiceInterface.updateScheduleTripTimeDate(tripId, '$scheduledTime');
    if (response.statusCode == 200) {
      final TripDetails? trip = TripDetailsModel.fromJson(response.body).data;
      if(trip != null) {
        // Don't let a schedule edit opened from trip history replace a different active trip.
        if(tripDetails == null || tripDetails?.id == trip.id) {
          tripDetails = trip;
        }
        _syncViewedTrip(trip);
      }
    }
    isStatusUpdating = false;
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<Response> convertToRegularTrip() async {
    isConvertToRegularLoading = true;
    update();

    Response response = await rideServiceInterface.convertToRegularTrip(
      tripRequestId: tripDetails!.id!,
    );
    if (response.statusCode == 200) {
      if(response.body['data'] != null) {
        tripDetails = TripDetailsModel.fromJson(response.body).data!;
        _syncViewedTrip(tripDetails!);
      }
    }
    isConvertToRegularLoading = false;
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<void> getRunningRideList() async{
    _isLoading = true;
    Response response = await rideServiceInterface.getRunningRideList();
    if(response.statusCode == 200 ){
      if(response.body['data'] != null){
        runningRideList = RideListModel.fromJson(response.body);
      }
    }
    _isLoading = false;
    update();
    if(response.statusCode != 200) {
      ApiChecker.checkApi(response);
    }
  }

  void setPickupNote() {
    _pickupNote = pickupNoteController.text.trim();
    update();
  }

  void clearPickupNote() {
    _pickupNote = '';
    pickupNoteController.clear();
    update();
  }

  void toggleInitialWidgetExpansion(){
    isInitialWidgetRoutesExpand = !isInitialWidgetRoutesExpand;
    update();
  }

  void toggleFemaleDriverSelection(bool value){
    isFemaleDriverSelected = value;
    update();
  }

}

class ThumbnailPathModel{
  final String? path;

  ThumbnailPathModel(this.path);
}