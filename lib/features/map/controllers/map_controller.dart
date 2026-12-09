import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'dart:math' as math;


class MapController extends GetxController implements GetxService {

  /// GetBuilder ids. Map updates are scoped so that a marker/polyline change
  /// rebuilds only the GoogleMap layer, not the whole screen.
  static const String mapLayerId = 'mapLayer';
  static const String mapSheetId = 'mapSheet';
  static const String mapControlsId = 'mapControls';
  static const String homeMapId = 'homeMap';
  static const String infoWindowId = 'infoWindow';

  static const String _driverMarkerId = 'driverPosition';
  static const PolylineId tripRouteId = PolylineId('trip_route');
  static const PolylineId driverRouteId = PolylineId('driver_route');
  static const double _fitBoundsPadding = 60;
  static const int _driverTweenSteps = 10;
  static const Duration _driverTweenStepDuration = Duration(milliseconds: 100);

  /// A socket position newer than this keeps the car off the polyline head (get-routes may be older).
  static const Duration liveDriverFreshness = Duration(seconds: 20);
  /// Below this speed (m/s) the GPS heading is noise, so the car keeps its last rotation.
  static const double _minHeadingSpeed = 1;
  /// Smaller moves than this (metres) are too short to derive a bearing from.
  static const double _minBearingMoveMeters = 5;

  final Map<String, BitmapDescriptor> _iconCache = {};
  final Map<String, Future<BitmapDescriptor>> _iconLoading = {};
  Timer? _driverTweenTimer;

  // The driver's newest position pushed on the trip channel (driver-location-updated).
  String? _liveDriverTripId;
  LatLng? _liveDriverPosition;
  double? _liveDriverRotation;
  DateTime? _liveDriverRecordedAt;
  DateTime? _liveDriverReceivedAt;

  Set<Marker>? nearestDeliveryManMarkers;
  bool _isLoading = false;
  Map<PolylineId, Polyline> polylines = {};
  Set<Marker> markers = HashSet<Marker>();
  GoogleMapController? mapController;
  List<LatLng> _polylineCoordinateList = [];
  bool isTrafficEnable = false;

  /// The driver route on the map: its get-routes `polyline_hash`, its encoded line and the
  /// `<tripId>:<status>` it was drawn for. Sent back as known_polyline_hash so an unchanged line
  /// is not resent. Cleared whenever that line is removed (map reset, a new trip route).
  String? _driverRouteHash;
  String? _driverRouteEncoded;
  String? _driverRouteKey;

  bool get isLoading => _isLoading;

  /// The tapped pickup/destination marker and its screen position (logical px, relative to the map).
  /// Drawn by MapInfoWindowWidget in the app's text style instead of the native InfoWindow.
  MapInfoWindowData? selectedInfoWindow;
  Offset? infoWindowOffset;

  @override
  void onInit() {
    initializeData();
    _warmIconCache();
    super.onInit();
  }

  @override
  void onClose() {
    _driverTweenTimer?.cancel();
    super.onClose();
  }

  void initializeData() {
    _driverTweenTimer?.cancel();
    markers = {};
    polylines = {};
    selectedInfoWindow = null;
    infoWindowOffset = null;
    _clearDriverRouteHash();
    _isLoading = false;
  }

  void _clearDriverRouteHash() {
    _driverRouteHash = null;
    _driverRouteEncoded = null;
    _driverRouteKey = null;
  }

  bool _isDriverRouteDrawn(String routeKey) => _driverRouteKey == routeKey
      && polylines.containsKey(driverRouteId) && _polylineCoordinateList.isNotEmpty;

  /// The hash of the driver route drawn for [routeKey] (`<tripId>:<status>`), or null when no such
  /// line is on the map (then get-routes must send the line in full).
  String? knownDriverRouteHash(String routeKey) => _isDriverRouteDrawn(routeKey) ? _driverRouteHash : null;

  /// get-routes answered "line unchanged" (encoded_polyline null): keeps the drawn line and runs the
  /// same arrival check and car placement as a full reply. Returns the kept encoded line, or null
  /// when the line for [routeKey] is no longer on the map (the caller then fetches it in full).
  String? keepDriverRoute(String routeKey, {bool mapBound = false}) {
    if(!_isDriverRouteDrawn(routeKey)) {
      return null;
    }
    final LatLng start = _polylineCoordinateList.first;
    final LatLng end = _polylineCoordinateList.last;
    isInsideCircle(start.latitude, start.longitude, end.latitude, end.longitude, Get.find<ConfigController>().config?.completionRadius ?? 50);
    if(mapBound) {
      boundMapScreen(start, end);
    }
    _placeDriverMarker(_polylineCoordinateList).then((bool notified) {
      if(!notified) {
        update([mapLayerId]);
      }
    });
    return _driverRouteEncoded;
  }

  void notifyMapController() {
    update([mapLayerId, mapSheetId]);
  }

  /// Returns the marker icon for [asset] at [width], decoding it only once.
  Future<BitmapDescriptor> cachedIcon(String asset, {int width = 50}) {
    final String key = '$asset@$width';
    final BitmapDescriptor? icon = _iconCache[key];
    if(icon != null) {
      return Future.value(icon);
    }
    return _iconLoading[key] ??= convertAssetToUnit8List(asset, width: width).then((bytes) {
      final BitmapDescriptor descriptor = BitmapDescriptor.bytes(bytes);
      _iconCache[key] = descriptor;
      return descriptor;
    }).whenComplete(() => _iconLoading.remove(key));
  }

  void _warmIconCache() {
    const List<(String, int)> icons = [
      (Images.fromIcon, 30),
      (Images.pickLocationIcon, 30),
      (Images.ongoingMarkerIcon, 30),
      (Images.carTop, 25),
      (Images.bike, 25),
      (Images.bikeTop, 25),
      (Images.mapLocationIcon, 100),
    ];
    for(final (String asset, int width) in icons) {
      cachedIcon(asset, width: width).catchError((_) => BitmapDescriptor.defaultMarker);
    }
  }

  void setMapController(GoogleMapController controller) {
    mapController = controller;
    _userCameraKey = null;
  }

  /// Called from a map screen's dispose: clears the shared field only when it
  /// still holds that screen's controller (another map may have replaced it).
  /// The GoogleMap widget disposes its own controller.
  void releaseMapController(GoogleMapController? controller) {
    if(controller != null && identical(mapController, controller)) {
      mapController = null;
      _userCameraKey = null;
      selectedInfoWindow = null;
      infoWindowOffset = null;
    }
  }

  void showInfoWindow(MapInfoWindowData data) {
    selectedInfoWindow = data;
    infoWindowOffset = null;
    update([infoWindowId]);
    refreshInfoWindowPosition();
  }

  void hideInfoWindow() {
    if(selectedInfoWindow == null) {
      return;
    }
    selectedInfoWindow = null;
    infoWindowOffset = null;
    update([infoWindowId]);
  }

  /// Re-projects the open info window onto the screen; call on every camera move.
  Future<void> refreshInfoWindowPosition() async {
    final MapInfoWindowData? data = selectedInfoWindow;
    final GoogleMapController? controller = mapController;
    if(data == null || controller == null) {
      return;
    }
    try {
      final ScreenCoordinate point = await controller.getScreenCoordinate(data.position);
      if(!identical(selectedInfoWindow, data)) {
        return;
      }
      // Android reports physical pixels, iOS logical points.
      final double ratio = GetPlatform.isAndroid ? Get.pixelRatio : 1;
      infoWindowOffset = Offset(point.x / ratio, point.y / ratio);
      update([infoWindowId]);
    } catch (_) {}
  }

  /// Trip id + status for which the user last moved the camera by hand.
  /// Automatic re-fits are skipped until the trip moves to another status.
  String? _userCameraKey;

  String _cameraContextKey() {
    final trip = Get.find<RideController>().tripDetails;
    return '${trip?.id}:${trip?.currentStatus}';
  }

  void markUserCameraGesture() {
    _userCameraKey = _cameraContextKey();
  }

  bool get _userMovedCamera => _userCameraKey != null && _userCameraKey == _cameraContextKey();

  /// Every camera move goes through here: no-op without a live map, and errors
  /// from a disposed or not-yet-laid-out map are swallowed.
  Future<void> _safeCamera(CameraUpdate update, {bool animate = true}) async {
    final GoogleMapController? controller = mapController;
    if(controller == null) {
      return;
    }
    try {
      if(animate) {
        await controller.animateCamera(update);
      } else {
        await controller.moveCamera(update);
      }
    } catch (_) {}
  }

  Future<void> moveCameraSafely(CameraUpdate update, {bool animate = true}) => _safeCamera(update, animate: animate);

  /// Fits [points] in one camera call, unless the user has moved the camera.
  Future<void> _fitPoints(List<LatLng> points) async {
    if(mapController == null || points.isEmpty || _userMovedCamera) {
      return;
    }
    await _safeCamera(CameraUpdate.newLatLngBounds(boundWithMaximumLatLngPoint(points), _fitBoundsPadding));
  }

  Future<void> showParcelAddressMarker(LatLng position, {required bool isSender}) async {
    final BitmapDescriptor icon = await cachedIcon(
      isSender ? Images.fromIcon : Images.pickLocationIcon,
      width: 30,
    );

    final Set<Marker> newMarkers = HashSet<Marker>.from(markers.where((marker) =>
        marker.markerId.value != 'parcel_sender' &&
        marker.markerId.value != 'parcel_receiver'));
    newMarkers.add(Marker(
      markerId: MarkerId(isSender ? 'parcel_sender' : 'parcel_receiver'),
      position: position,
      anchor: const Offset(0.4, 0.8),
      icon: icon,
    ));
    markers = newMarkers;

    _safeCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: position, zoom: 16)),
    );
    update([mapLayerId]);
  }

  void clearParcelAddressMarkers() {
    markers.removeWhere((marker) =>
        marker.markerId.value == 'parcel_sender' ||
        marker.markerId.value == 'parcel_receiver');
    update([mapLayerId]);
  }

  /// Draws the pickup->destination route. By default it is the active trip's
  /// ([RideController.encodedPolyLine]); pass [encoded] and [trip] to draw another trip
  /// (e.g. a scheduled trip being viewed) without touching the active one.
  Future<void> getPolyline({String? encoded, TripDetails? trip}) async {
    final String encodedPolyLine = encoded ?? Get.find<RideController>().encodedPolyLine;
    if(encodedPolyLine.isNotEmpty) {
      List<LatLng> polylineCoordinates = [];
      List<LatLng> result = decodeEncodedPolyline(encodedPolyLine);
      if (result.isNotEmpty) {
        for (var point in result) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }
        // A new trip route never sits beside a stale driver route.
        polylines.remove(driverRouteId);
        _clearDriverRouteHash();
        // setFromToMarker emits the single map update for this change.
        _addPolyLine(polylineCoordinates, tripRouteId, notify: false);
        _polylineCoordinateList = polylineCoordinates;

        setFromToMarker(
          LatLng(result[0].latitude, result[0].longitude),
          LatLng(result[result.length-1].latitude, result[result.length-1].longitude),
          latLongList: _polylineCoordinateList,
          trip: trip,
        );
      }
    }
  }

  List<LatLng> decodeEncodedPolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;
      LatLng p = LatLng((lat / 1E5).toDouble(), (lng / 1E5).toDouble());
      poly.add(p);
    }
    return poly;
  }

  /// The pickup->destination route and the live driver route use separate ids.
  /// The driver route supersedes the trip route while a trip is active.
  void _addPolyLine(List<LatLng> polylineCoordinates, PolylineId id, {bool notify = true}) {
    if(id == driverRouteId) {
      polylines.remove(tripRouteId);
    }
    Polyline polyline = Polyline(
      polylineId: id,
      points: polylineCoordinates,
      width: 5,
      color: Theme.of(Get.context!).primaryColor,
    );
    polylines[id] = polyline;
    if(notify) {
      update([mapLayerId]);
    }
  }

  Future <void> searchDeliveryMen() async {
    final BitmapDescriptor carMarkerIcon = await cachedIcon(Images.carTop, width: 25);
    final BitmapDescriptor bikeMarkerIcon = await cachedIcon(Images.bikeTop, width: 25);
    nearestDeliveryManMarkers = {};
    for(int i = 0; i < Get.find<RideController>().nearestDriverList.length; i++) {

      MarkerId markerId = MarkerId('rider_$i');
      nearestDeliveryManMarkers!.add(Marker(
        markerId: markerId,
        visible: true,
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        position: LatLng(double.parse(Get.find<RideController>().nearestDriverList[i].latitude!), double.parse(Get.find<RideController>().nearestDriverList[i].longitude!)),
        icon: Get.find<RideController>().nearestDriverList[i].category == 'motor_bike'? bikeMarkerIcon : carMarkerIcon,
      ));

    }
    update([homeMapId]);
  }

  double sheetHeight = 0;
  void setContainerHeight(double height , bool notify){
    sheetHeight = height;
    if(notify){
      update([mapLayerId, mapSheetId]);
    }

  }

  /// [trip] is the trip the markers belong to; null means the active trip.
  void setFromToMarker(LatLng from, LatLng to,{bool isBound = true, required List<LatLng>latLongList, TripDetails? trip}) async{
    final TripDetails? markerTrip = trip ?? Get.find<RideController>().tripDetails;
    final String? tripStatus = markerTrip?.currentStatus;
    if(tripStatus == AppConstants.ongoing || tripStatus == AppConstants.completed) {
      from = _latLngFromGeoJson(markerTrip?.startCoordinates?.coordinates) ?? from;
    }
    if(tripStatus == AppConstants.completed) {
      to = _latLngFromGeoJson(markerTrip?.dropCoordinates?.coordinates) ?? to;
    }
    List<LatLng> intermediateCoordinates = [];
    int markerId = 0;
    final BitmapDescriptor fromMarker = await cachedIcon(Images.fromIcon, width: 30);
    final BitmapDescriptor toMarker = await cachedIcon(Images.pickLocationIcon, width: 30);
    final BitmapDescriptor intermediateIcon = await cachedIcon(Images.ongoingMarkerIcon, width: 30);

    // Build the new set locally (keeping the live car marker) and assign it once,
    // so a rebuild during the awaits never renders an empty map.
    final Set<Marker> newMarkers = HashSet<Marker>.from(markers.where((marker) => marker.markerId.value == _driverMarkerId));

    newMarkers.add(Marker(
      markerId: const MarkerId('from'),
      position: from,
      anchor: const Offset(0.4, 0.7),
      consumeTapEvents: true,
      onTap: () => showInfoWindow(MapInfoWindowData(
        position: from,
        title: markerTrip?.pickupAddress ?? '',
        snippet: 'pick_up_location'.tr,
      )),
      icon:  fromMarker,
    ));

    newMarkers.add(Marker(
      markerId: const MarkerId('to'),
      position: to,
      anchor: const Offset(0.4, 0.8),
      consumeTapEvents: true,
      onTap: () => showInfoWindow(MapInfoWindowData(
        position: to,
        title: markerTrip?.destinationAddress ?? '',
        snippet: 'destination'.tr,
      )),
      icon:  toMarker,
    ));

     final String? intermediateJson = trip != null
         ? trip.intermediateCoordinates : Get.find<RideController>().currentTripDetails?.intermediateCoordinates;
     if(intermediateJson != null){
       try {
         final List<dynamic> parsedList = jsonDecode(intermediateJson);
         for(final dynamic item in parsedList) {
           intermediateCoordinates.add(LatLng((item[0] as num).toDouble(), (item[1] as num).toDouble()));
         }
       } catch (_) {}

     }else {
       if(Get.find<LocationController>().extraOneRoute){
         intermediateCoordinates.add(LatLng(Get.find<LocationController>().extraRouteAddress?.latitude ?? 0, Get.find<LocationController>().extraRouteAddress?.longitude ?? 0));
       }
       if(Get.find<LocationController>().extraTwoRoute){
         intermediateCoordinates.add(LatLng(Get.find<LocationController>().extraRouteTwoAddress?.latitude ?? 0, Get.find<LocationController>().extraRouteTwoAddress?.longitude ?? 0));
       }

     }


    for (var coordinates in intermediateCoordinates) {
      newMarkers.add(Marker(
        markerId: MarkerId((markerId++).toString()),
        position: coordinates,
        anchor: const Offset(0.4, 0.8),
        icon:  intermediateIcon,
      ));
    }
    markers = newMarkers;


    if(isBound){
      _fitPoints(latLongList.isNotEmpty ? latLongList : [from, to]);
    }

    update([mapLayerId]);
  }

  /// GeoJSON points are [longitude, latitude].
  LatLng? _latLngFromGeoJson(List<double>? coordinates) {
    try {
      if(coordinates == null || coordinates.length < 2) {
        return null;
      }
      return LatLng(coordinates[1], coordinates[0]);
    } catch (_) {
      return null;
    }
  }

  void updateMarkerAndCircle({LatLng? latLng}) async {
    final BitmapDescriptor car = await cachedIcon(Images.mapLocationIcon, width: 100);

    final Set<Marker> newMarkers = HashSet<Marker>.from(markers.where((marker) => marker.markerId.value != "my_location"));
    if(Get.find<RideController>().tripDetails != null && _polylineCoordinateList.isNotEmpty) {
      newMarkers.add(Marker(
        markerId: const MarkerId('my_location'),
        position: latLng ?? _polylineCoordinateList.first,
        rotation: _calculateBearing(
          _polylineCoordinateList.first,
          _polylineCoordinateList.length > 1 ?  _polylineCoordinateList[1] : _polylineCoordinateList.last,
        ),
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: car,
      ));
      markers = newMarkers;
      update([mapLayerId]);
    } else {
      markers = newMarkers;
    }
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

  Future<Uint8List> convertAssetToUnit8List(String imagePath, {int width = 50}) async {
    ByteData data = await rootBundle.load(imagePath);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format:ui. ImageByteFormat.png))!.buffer.asUint8List();
  }

  void setOwnCurrentLocation(LatLng? latLng) async{
    final BitmapDescriptor myIcon = await cachedIcon(Images.mapLocationIcon, width: 100);

    //LatLng? latlng = await Get.find<LocationController>().getCurrentPosition();

    final Set<Marker> newMarkers = HashSet<Marker>.from(markers.where((marker) => marker.markerId.value != "my_location"));
    if(latLng != null){
      newMarkers.add( Marker(
          markerId: const MarkerId("my_location"),
          position: latLng,
          rotation: 192.8334901395799,
          draggable: false,
          zIndexInt: 2,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          icon: myIcon));

      _safeCamera(CameraUpdate.newCameraPosition(CameraPosition(
          bearing: 192.8334901395799,
          target: latLng,
          tilt: 0,
          zoom: 16
      )));
    }
    markers = newMarkers;
    update([mapLayerId]);
  }


  /// Draws the live driver route. [polylineHash] and [routeKey] (`<tripId>:<status>`) are kept with
  /// the line so the next get-routes call can skip an unchanged line (see [knownDriverRouteHash]).
  Future<void> getDriverToPickupOrDestinationPolyline(String? lines,{bool mapBound = false, String? polylineHash, String? routeKey}) async {
    if(lines != null && lines.isNotEmpty) {
      List<LatLng> polylineCoordinates = [];
      List<LatLng> result = decodeEncodedPolyline(lines);
      if (result.isNotEmpty) {
        for (var point in result) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }
        isInsideCircle(result[0].latitude, result[0].longitude, result[result.length-1].latitude, result[result.length-1].longitude, Get.find<ConfigController>().config?.completionRadius ?? 50);
        // One map update per tick: the polyline is published together with the
        // driver marker by _placeDriverMarker.
        _addPolyLine(polylineCoordinates, driverRouteId, notify: false);
        _polylineCoordinateList = polylineCoordinates;
        _driverRouteHash = routeKey != null ? polylineHash : null;
        _driverRouteEncoded = lines;
        _driverRouteKey = routeKey;

        if(mapBound){
          boundMapScreen(LatLng(result[0].latitude, result[0].longitude), LatLng(result[result.length-1].latitude, result[result.length-1].longitude));
        }

        final bool notified = await _placeDriverMarker(_polylineCoordinateList);
        if(!notified) {
          update([mapLayerId]);
        }
      }
    }
  }

  Future<void> updateDriverMarker(List<LatLng> latLngList) async {
    await _placeDriverMarker(latLngList);
  }

  /// Moves the driver marker to the head of [latLngList], tweening over ~1 s.
  /// While a fresh socket position exists it is used instead, because the route can be
  /// up to one poll older than the socket. Returns true when it emitted a map update.
  Future<bool> _placeDriverMarker(List<LatLng> latLngList) async {
    final trip = Get.find<RideController>().tripDetails;
    if(trip == null || latLngList.isEmpty) {
      return false;
    }

    if(hasFreshLiveDriverPosition(trip.id)) {
      return _moveDriverMarker(_liveDriverPosition!, _liveDriverRotation ?? 0);
    }

    return _moveDriverMarker(latLngList.first, _calculateBearing(
      latLngList.first,
      latLngList.length > 1 ?  latLngList[1] : latLngList.last,
    ));
  }

  /// True when a socket position for [tripId] arrived within [liveDriverFreshness].
  bool hasFreshLiveDriverPosition(String? tripId) {
    return tripId != null && tripId == _liveDriverTripId && _liveDriverPosition != null
        && _liveDriverReceivedAt != null
        && DateTime.now().difference(_liveDriverReceivedAt!) < liveDriverFreshness;
  }

  void resetLiveDriverPosition() {
    _liveDriverTripId = null;
    _liveDriverPosition = null;
    _liveDriverRotation = null;
    _liveDriverRecordedAt = null;
    _liveDriverReceivedAt = null;
  }

  /// Applies a driver position pushed on the trip channel: drops samples older than the last one,
  /// rotates the car by the GPS heading (or the direction of travel) and tweens it there.
  /// Returns false when the sample was dropped.
  bool applyLiveDriverLocation(String tripId, LatLng position, {double? heading, double? speed, DateTime? recordedAt}) {
    if(_liveDriverTripId != tripId) {
      resetLiveDriverPosition();
      _liveDriverTripId = tripId;
    }
    if(recordedAt != null && _liveDriverRecordedAt != null && !recordedAt.isAfter(_liveDriverRecordedAt!)) {
      return false;
    }

    final Marker? currentCar = _driverMarker;
    final LatLng? previous = _liveDriverPosition ?? currentCar?.position;
    final bool isMoving = speed == null || speed >= _minHeadingSpeed;
    double? rotation;
    if(heading != null && heading >= 0 && heading <= 360 && isMoving) {
      rotation = heading;
    }else if(previous != null && distanceBetween(previous.latitude, previous.longitude, position.latitude, position.longitude) >= _minBearingMoveMeters) {
      rotation = _calculateBearing(previous, position);
    }
    rotation ??= _liveDriverRotation ?? currentCar?.rotation ?? 0;

    _liveDriverPosition = position;
    _liveDriverRotation = rotation;
    _liveDriverRecordedAt = recordedAt ?? _liveDriverRecordedAt;
    _liveDriverReceivedAt = DateTime.now();

    // Arrival check from the live position, so it does not wait for the next route poll.
    if(polylines.containsKey(driverRouteId) && _polylineCoordinateList.isNotEmpty) {
      final LatLng routeEnd = _polylineCoordinateList.last;
      isInsideCircle(position.latitude, position.longitude, routeEnd.latitude, routeEnd.longitude,
          Get.find<ConfigController>().config?.completionRadius ?? 50);
    }

    _moveDriverMarker(position, rotation);
    return true;
  }

  /// Puts the car back at the last socket position after the map was reset (e.g. MapScreen opened),
  /// so it does not wait for the next route or socket update.
  void restoreLiveDriverMarker() {
    final String? tripId = Get.find<RideController>().tripDetails?.id;
    if(_driverMarker == null && hasFreshLiveDriverPosition(tripId)) {
      _moveDriverMarker(_liveDriverPosition!, _liveDriverRotation ?? 0);
    }
  }

  Marker? get _driverMarker {
    for(final Marker marker in markers) {
      if(marker.markerId.value == _driverMarkerId) {
        return marker;
      }
    }
    return null;
  }

  /// Tweens the driver marker from where it is now to [target] over ~1 s (or places it directly
  /// when there is no car yet). Returns true when it emitted a map update.
  Future<bool> _moveDriverMarker(LatLng target, double rotation) async {
    final trip = Get.find<RideController>().tripDetails;
    if(trip == null) {
      return false;
    }

    final BitmapDescriptor icon = await cachedIcon(trip.vehicleCategory?.type == 'car'? Images.carTop : Images.bike, width: 25);

    final LatLng? start = _driverMarker?.position;

    _driverTweenTimer?.cancel();
    if(start == null || start == target) {
      _setDriverMarker(target, rotation, icon);
      update([mapLayerId]);
      return true;
    }

    final LatLng from = start;
    int step = 1;
    _setDriverMarker(_lerpLatLng(from, target, step / _driverTweenSteps), rotation, icon);
    update([mapLayerId]);
    _driverTweenTimer = Timer.periodic(_driverTweenStepDuration, (timer) {
      step++;
      if(step >= _driverTweenSteps) {
        timer.cancel();
        _setDriverMarker(target, rotation, icon);
      } else {
        _setDriverMarker(_lerpLatLng(from, target, step / _driverTweenSteps), rotation, icon);
      }
      update([mapLayerId]);
    });
    return true;
  }

  /// Replaces the driver marker in one step (new set, then assign).
  void _setDriverMarker(LatLng position, double rotation, BitmapDescriptor icon) {
    final Set<Marker> newMarkers = HashSet<Marker>.from(markers.where((marker) => marker.markerId.value != _driverMarkerId));
    newMarkers.add(Marker(
      markerId: const MarkerId(_driverMarkerId),
      position: position,
      rotation: rotation,
      draggable: false,
      zIndexInt: 2,
      flat: true,
      anchor: const Offset(0.5, 0.5),
      icon: icon,
    ));
    markers = newMarkers;
  }

  LatLng _lerpLatLng(LatLng from, LatLng to, double t) {
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }

  bool _isInside = false;
  bool get isInside => _isInside;

  double distanceBetween(double startLatitude, double startLongitude, double endLatitude, double endLongitude) {
    double distance = Geolocator.distanceBetween(startLatitude, startLongitude, endLatitude, endLongitude);
    return distance; // Distance in meters
  }

  void isInsideCircle(double lat, double lng, double latCenter, double lngCenter, double radius) {
    // Calculate the distance between two points using Haversine formula
    double distance = distanceBetween(lat, lng, latCenter, lngCenter);
    // Check if the distance is less than or equal to the radius
    _isInside = (distance <= radius) ? true : false;
  }


  void setMarkersInitialPosition(){
    if(Get.find<RideController>().encodedPolyLine.isNotEmpty) {
      List<LatLng> markers = decodeEncodedPolyline(Get.find<RideController>().encodedPolyLine);
      if(markers.isEmpty) {
        return;
      }
      setFromToMarker(
          LatLng(markers[0].latitude, markers[0].longitude),
          LatLng(markers[markers.length-1].latitude, markers[markers.length-1].longitude),
          isBound: false,latLongList: markers
      );
    }
  }

  /// Fits both points (bounds from min/max latitude and longitude) in one camera call.
  void boundMapScreen(LatLng startingPoint , LatLng endingPoint){
    _fitPoints([startingPoint, endingPoint]);
  }


  LatLngBounds boundWithMaximumLatLngPoint(List<LatLng> list) {
    assert(list.isNotEmpty);
    var firstLatLng = list.first;
    var s = firstLatLng.latitude,
        n = firstLatLng.latitude,
        w = firstLatLng.longitude,
        e = firstLatLng.longitude;
    for (var i = 1; i < list.length; i++) {
      var latlng = list[i];
      s = min(s, latlng.latitude);
      n = max(n, latlng.latitude);
      w = min(w, latlng.longitude);
      e = max(e, latlng.longitude);
    }
    return LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e));
  }

  void toggleTrafficView(){
    isTrafficEnable = !isTrafficEnable;
    update([mapLayerId, mapControlsId]);
  }

}

class MapInfoWindowData {
  final LatLng position;
  final String title;
  final String snippet;
  const MapInfoWindowData({required this.position, required this.title, required this.snippet});
}
