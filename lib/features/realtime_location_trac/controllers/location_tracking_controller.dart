import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/domain/model/track_details_model.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/domain/service/location_tracking_service_interface.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'dart:math' as math;


class LocationTrackingController extends GetxController implements GetxService{
  final LocationTrackingServiceInterface locationTrackingServiceInterface;
  LocationTrackingController({required this.locationTrackingServiceInterface});

  static const int _markerIconWidth = 25;

  bool isLoading = false;
  RideTrackDetailsModel? rideTrackDetailsModel;
  /// The driver's latest position, or null until a poll returns a usable location.
  LatLng? currentPosition;
  Set<Marker> markers = {};
  List<LatLng> _polylineCoordinateList = [];

  Set<Polyline> polylines = {};

  /// Clears the previous session's data. The controller is permanent, so a new
  /// tracking link would otherwise show the last trip until the first poll returns.
  /// Called from initState, so it does not call update().
  void resetTracking() {
    rideTrackDetailsModel = null;
    currentPosition = null;
    markers = {};
    polylines = {};
    _polylineCoordinateList = [];
  }

  Future<void> getTrackingDetails(String trackingId) async{

    Response? response = await locationTrackingServiceInterface.getRideTrackingDetails(trackingId);
    if(response!.statusCode == 200){
      rideTrackDetailsModel = RideTrackDetailsModel.fromJson(response.body);
      _polylineCoordinateList = Get.find<MapController>().decodeEncodedPolyline(rideTrackDetailsModel?.data?.encodedPolyline ?? '');
      await _updateDriverMarker(_polylineCoordinateList, rideTrackDetailsModel?.data?.vehicleType);
      _addPolyLine(_polylineCoordinateList);
      currentPosition = _driverPosition() ?? currentPosition;
    }else{
      showCustomSnackBar('invalid_tracking_link'.tr, subMessage: 'the_tracking_link_is_invalid_expired'.tr);
      LoginHelper().route(null);
    }

    update();
  }

  /// The first polyline point, or the driver's reported lat/lng when the polyline is empty.
  LatLng? _driverPosition() {
    if(_polylineCoordinateList.isNotEmpty) {
      return _polylineCoordinateList.first;
    }
    final double? latitude = double.tryParse(rideTrackDetailsModel?.data?.latitude ?? '');
    final double? longitude = double.tryParse(rideTrackDetailsModel?.data?.longitude ?? '');
    if(latitude == null || longitude == null) {
      return null;
    }
    return LatLng(latitude, longitude);
  }

  Future<void> _updateDriverMarker(List<LatLng> latLngList, String? vehicleCategoryType) async{
    if(latLngList.isEmpty) {
      markers = {};
      return;
    }

    final MapController mapController = Get.find<MapController>();
    final BitmapDescriptor vehicleIcon = await mapController.cachedIcon(
      vehicleCategoryType == 'car' ? Images.carTop : Images.bike, width: _markerIconWidth,
    );
    final BitmapDescriptor destinationIcon = await mapController.cachedIcon(Images.pickLocationIcon, width: _markerIconWidth);

    markers = {
      Marker(
        markerId: const MarkerId('driverPosition'),
        position: latLngList.first,
        rotation: _calculateBearing(
          latLngList.first,
          latLngList.length > 1 ?  latLngList[1] : latLngList.last,
        ),
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: vehicleIcon,
      ),
      Marker(
        markerId: const MarkerId('destination'),
        position: latLngList.last,
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: destinationIcon,
      ),
    };
  }

  double _calculateBearing(LatLng startPoint, LatLng endPoint) {
    final double startLat = _toRadians(startPoint.latitude);
    final double startLng = _toRadians(startPoint.longitude);
    final double endLat = _toRadians(endPoint.latitude);
    final double endLng = _toRadians(endPoint.longitude);

    final double deltaLng = endLng - startLng;

    final double y = math.sin(deltaLng) * math.cos(endLat);
    final double x = math.cos(startLat) * math.sin(endLat) -
        math.sin(startLat) * math.cos(endLat) * math.cos(deltaLng);

    final double bearing = math.atan2(y, x);

    return (_toDegrees(bearing) + 360) % 360;
  }

  double _toRadians(double degrees) => degrees * (math.pi / 180.0);

  double _toDegrees(double radians) => radians * (180.0 / math.pi);

  void _addPolyLine(List<LatLng> polylineCoordinates) {
    polylines = {};
    if(polylineCoordinates.isEmpty) {
      return;
    }

    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      points: polylineCoordinates,
      width: 5,
      color: Theme.of(Get.context!).primaryColor,
    );

    polylines.add(polyline);
  }

}
