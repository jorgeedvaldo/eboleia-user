import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/place_details_model.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/prediction_model.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/zone_response.dart';
import 'package:ride_sharing_user_app/features/location/domain/services/location_service_interface.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/location_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';

enum LocationType{from, to, extraOne, extraTwo, location, accessLocation, senderLocation, receiverLocation}


class LocationController extends GetxController implements GetxService {
  final LocationServiceInterface locationServiceInterface;
  LocationController({required this.locationServiceInterface});

  Position _position = Position(longitude: 0, latitude: 0, timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1, altitudeAccuracy: 1, headingAccuracy: 1);
  Position _pickPosition = Position(longitude: 0, latitude: 0, timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1, altitudeAccuracy: 1, headingAccuracy: 1);
  Address? fromAddress;
  Address? toAddress;
  Address? extraRouteAddress;
  Address? extraRouteTwoAddress;
  Address? parcelSenderAddress;
  Address? parcelReceiverAddress;
  bool _loading = false;
  String _address = '';
  String _pickAddress = '';
  List<AddressModel>? _addressList;
  bool _isLoading = false;
  bool _inZone = false;
  String? _zoneID;
  bool _buttonDisabled = true;
  GoogleMapController? mapController;
  PredictionModel? _predictionList;
  bool _updateAddAddressData = true;
  // Where the map opens before the rider's position is known: Luanda city centre.
  LatLng _initialPosition = const LatLng(-8.8383, 13.2344);
  bool addEntrance = false;
  int currentExtraRoute = 0;
  bool extraOneRoute = false;
  bool extraTwoRoute = false;
  bool resultShow = false;
  bool picking = false;
  LocationType locationType = LocationType.from;
  Address? addAddress;
  PredictionModel? get predictionList => _predictionList;
  bool get isLoading => _isLoading;
  bool get loading => _loading;
  Position get position => _position;
  Position get pickPosition => _pickPosition;
  String get address => _address;
  String get pickAddress => _pickAddress;
  List<AddressModel>? get addressList => _addressList;
  bool get inZone => _inZone;
  String? get zoneID => _zoneID;
  bool get buttonDisabled => _buttonDisabled;
  LatLng get initialPosition => _initialPosition;

  final TextEditingController locationController = TextEditingController();
  final TextEditingController entranceController = TextEditingController();
  final TextEditingController pickupLocationController = TextEditingController();
  final TextEditingController destinationLocationController = TextEditingController();
  final TextEditingController extraRouteOneController = TextEditingController();
  final TextEditingController extraRouteTwoController = TextEditingController();
  final FocusNode entranceNode = FocusNode();

  // Place autocomplete: debounce, minimum length, response sequencing and a Places session token.
  static const Duration _searchDebounce = Duration(milliseconds: 400);
  static const int _minSearchLength = 3;
  int _searchSeq = 0;
  String? _placesSessionToken;
  DateTime? _placesSessionLastUsedAt;
  /// A search left without picking a place never reaches place details (which ends the session),
  /// so an idle session is replaced instead of being reused by the next, unrelated search.
  static const Duration _placesSessionIdleLimit = Duration(minutes: 3);

  // Pin-drag reverse geocoding: debounce after the camera stops, small-move skip and response sequencing.
  static const Duration _geoDebounce = Duration(milliseconds: 600);
  static const double _minGeoMoveMeters = 20;

  /// Startup reverse geocode is skipped when a known address (saved, or resolved earlier in
  /// this session) lies within this distance of the current position (MAP10).
  static const double _reuseAddressWithinMeters = 50;
  /// The last current-location geocode of this session, with its zone.
  Address? _lastCurrentLocationAddress;
  int _geoSeq = 0;
  LatLng? _pendingGeoLatLng;
  /// The last reverse-geocoded point and the address it resolved to, kept as a pair so a small
  /// pin move reuses that address, never one that belongs to another place.
  LatLng? _lastGeoLatLng;
  String _lastGeoAddress = '';
  bool _lastGeoInZone = false;
  /// Set when a search result moves the pin: the camera idle at that point must keep the
  /// searched text instead of geocoding it again. Any other point is geocoded.
  LatLng? _searchPickLatLng;
  /// The point [_pickAddress] describes. "Pick Location" only accepts the pin when this is
  /// where the pin is (U-R9: the text was another place's while the point was the map centre).
  LatLng? _pickAddressLatLng;
  static const double _pickAddressMatchMeters = 30;

  /// Whether the pin's address text belongs to the pin's point.
  bool get pickAddressMatchesPosition {
    final LatLng? at = _pickAddressLatLng;
    if (at == null || _pickAddress.isEmpty) return false;
    return Geolocator.distanceBetween(at.latitude, at.longitude, _pickPosition.latitude, _pickPosition.longitude) <= _pickAddressMatchMeters;
  }

  /// Called when a map picker opens at [target]. Starts the pin with the text that belongs to
  /// that point ([address], when it is the place the picker opens on) or no text until the pin
  /// is geocoded, and drops whatever another picker left behind. Does not notify listeners,
  /// so it is safe from initState.
  void startPicking(LatLng target, {Address? address}) {
    _geoSeq++;
    _pendingGeoLatLng = null;
    _searchPickLatLng = null;
    _lastGeoLatLng = null;
    _lastGeoAddress = '';
    _pickPosition = _positionFrom(target);
    final bool sameplace = (address?.address?.isNotEmpty ?? false) && address?.latitude != null && address?.longitude != null
        && Geolocator.distanceBetween(address!.latitude!, address.longitude!, target.latitude, target.longitude) <= _pickAddressMatchMeters;
    _pickAddress = sameplace ? address.address! : '';
    _pickAddressLatLng = sameplace ? target : null;
    _loading = false;
  }

  void initAddLocationData() {
    addEntrance = false;
    extraTwoRoute = false;
    extraOneRoute = false;
    resultShow = false;
    currentExtraRoute = 0;
    _isLoading = false;
    _loading = false;
    _lastGeoLatLng = null;
    _pickPosition = Position(longitude: 0, latitude: 0, timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1, altitudeAccuracy: 1, headingAccuracy: 1);
  }

  void initTextControllers() {
    locationController.clear();
    _pickAddress = '';
    _pickAddressLatLng = null;
    _lastGeoLatLng = null;
    _lastGeoAddress = '';
    _searchPickLatLng = null;
    pickupLocationController.text = '';
    destinationLocationController.text = '';
    extraRouteOneController.text = '';
    extraRouteTwoController.text = '';
    entranceController.text = '';
  }

  void initParcelData() {
    parcelSenderAddress = null;
    parcelReceiverAddress = null;
  }

  void setAddEntrance() {
    addEntrance = !addEntrance;
    update();
  }

  void setPickUp(Address? address) {
    pickupLocationController.text = address?.address ?? '';
    fromAddress = address;
  }

  void setDestination(Address? address) {
    destinationLocationController.text = address?.address ?? '';
    toAddress = address;
  }

  @override
  void onInit(){
    super.onInit();
    getCurrentLocation().then((Address? current) {
      if(current != null) {
        adoptCurrentPosition(LatLng(current.latitude!, current.longitude!), resolved: current);
      }
    });
  }

  @override
  void onClose() {
    _addressRetryTimer?.cancel();
    super.onClose();
  }


  void setExtraRoute({bool remove = false}) {
    if(remove){
      currentExtraRoute = currentExtraRoute - 1;
      if(currentExtraRoute == 1){
        extraTwoRoute = false;
        extraRouteOneController.clear();
        extraRouteAddress = null;
      }else{
        extraOneRoute = false;
        extraRouteTwoController.clear();
        extraRouteTwoAddress = null;
      }
    }else{
      if(currentExtraRoute < 2){
        currentExtraRoute = currentExtraRoute + 1;

        if(currentExtraRoute == 1){
          extraOneRoute = true;
        }if(currentExtraRoute == 2){
          extraTwoRoute = true;
        }
      }
    }

    if (kDebugMode) {
      print('=======extra===>$currentExtraRoute');
    }
    update();
  }


  /// Animates [controller] without letting an error from a disposed map escape (U-M6).
  void _animateCamera(GoogleMapController controller, CameraUpdate update) {
    controller.animateCamera(update).catchError((_) {});
  }

  /// One-shot fix with a 10 s limit; falls back to the last known position (mobile) or a quick
  /// network-based fix (web) when a fresh fix can't be obtained in time (e.g. GPS off or indoors).
  Future<Position> _getPositionWithFallback() => LocationHelper.currentPositionWithFallback();

  Future<Address?> getCurrentLocation({bool isAnimate = true, GoogleMapController? mapController, LocationType type = LocationType.from}) async {
    bool isSuccess = await checkPermission(() {});
    Address? addressModel;
    if(isSuccess) {
      try {
        Position newLocalData = await _getPositionWithFallback();
        _position = newLocalData;
        _initialPosition = LatLng(_position.latitude, _position.longitude);
        if(isAnimate && mapController != null) {
          _animateCamera(mapController, CameraUpdate.newCameraPosition(CameraPosition(target: _initialPosition, zoom: 15)));
        }
        if(type == LocationType.from){
          _pickPosition = Position(
              latitude: position.latitude, longitude: position.longitude, timestamp: DateTime.now(),
              heading: 1, accuracy: 1, altitude: 1, speedAccuracy: 1, speed: 1, altitudeAccuracy: 1, headingAccuracy: 1);
          final Address? nearbyAddress = _knownAddressNear(_initialPosition);
          if(nearbyAddress != null) {
            // Still at a known place: reuse its address and zone instead of geocoding again.
            addressModel = _applyKnownAddress(nearbyAddress, _initialPosition);
          } else {
            // geocode-api also returns the zone; get-zone-id is only the fallback for older servers.
            final Response geoResponse = await locationServiceInterface.getAddressFromGeocode(_initialPosition);
            String address = _applyInitialGeocode(geoResponse, _initialPosition);
            ZoneResponseModel responseModel = _zoneFromGeocode(geoResponse)
                ?? await getZone(_position.latitude.toString(), _position.longitude.toString());

            if(responseModel.isSuccess && responseModel.zoneId != null) {
              addressModel = Address(
                latitude: newLocalData.latitude, longitude: newLocalData.longitude,
                address: address, zoneId: responseModel.zoneId,
              );
              if(address.trim().isNotEmpty) {
                _lastCurrentLocationAddress = addressModel;
              }
            }
          }
        }

        // A single fix is enough here; no continuous position stream.
        if (mapController != null) {
          Get.find<MapController>().updateMarkerAndCircle(latLng: LatLng(newLocalData.latitude, newLocalData.longitude));
        }
      }catch(e){
        if (kDebugMode) {
          print(e);
        }
      }
      if (mapController != null) {
        _animateCamera(mapController, CameraUpdate.newCameraPosition(
          CameraPosition(target: LatLng(_initialPosition.latitude, _initialPosition.longitude), zoom: 16),
        ));
      }

      update();
    }
    return addressModel;
  }



  /// The saved address, or the last current-location result of this session, when it has an
  /// address and a zone and lies within [_reuseAddressWithinMeters] of [latLng].
  Address? _knownAddressNear(LatLng latLng) {
    Address? saved;
    try {
      saved = getUserAddress();
    } catch (_) {}
    for(final Address? candidate in [_lastCurrentLocationAddress, saved]) {
      if(candidate == null || candidate.latitude == null || candidate.longitude == null) continue;
      if((candidate.address?.trim().isEmpty ?? true) || (candidate.zoneId?.isEmpty ?? true)) continue;
      if(Geolocator.distanceBetween(candidate.latitude!, candidate.longitude!, latLng.latitude, latLng.longitude)
          <= _reuseAddressWithinMeters) {
        return candidate;
      }
    }
    return null;
  }

  /// Applies [known] like a geocode reply would (pickup field, zone) and returns the
  /// current location with that address and zone.
  Address _applyKnownAddress(Address known, LatLng latLng) {
    _address = known.address!;
    pickupLocationController.text = _address;
    fromAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: _address);
    _zoneID = known.zoneId;
    _inZone = true;
    update();
    return Address(latitude: latLng.latitude, longitude: latLng.longitude, address: _address, zoneId: _zoneID);
  }

  Future<LatLng?> getCurrentPosition({GoogleMapController? mapController}) async {
    bool isSuccess = await checkPermission(() {});
    LatLng? latLng;
    if(isSuccess) {
      try {
        Position newLocalData = await _getPositionWithFallback();
        latLng = LatLng(newLocalData.latitude, newLocalData.longitude);
      }catch(e){
        if (kDebugMode) {
          print(e);
        }
      }

      if (mapController != null && latLng != null) {
        _animateCamera(mapController, CameraUpdate.newCameraPosition(
          CameraPosition(target: LatLng(latLng.latitude, latLng.longitude), zoom: 16),
        ));
      }

      update();
    }
    return latLng;
  }


  bool selectLocation = false;
  Future<ZoneResponseModel> getZone(String lat, String long) async {
    _isLoading = true;
    update();
    ZoneResponseModel responseModel;
    Response response = await locationServiceInterface.getZone(lat, long);
    if(response.statusCode == 200 && response.body['data'] != null && response.body['data']['id'] != null) {
      _zoneID = response.body['data']['id'].toString();
      // Get.find<ApiClient>().updateHeader(Get.find<ApiClient>().token, null,zoneId: _zoneID);
      _inZone = true;
      responseModel = ZoneResponseModel(true, '', _zoneID);
    }else {
      _inZone = false;
      responseModel = ZoneResponseModel(false, response.statusText, null);
    }
    _isLoading = false;
    update();
    return responseModel;
  }

  /// The saved location follows the rider: once a fix is more than this far from it, the fix
  /// becomes the saved location (home address line, zone header, default pickup).
  static const double _followRiderMeters = 100;
  bool _adoptingPosition = false;

  /// Makes [latLng], the rider's current position, the saved location when it lies more than
  /// [_followRiderMeters] from it and is inside a service zone. [resolved] skips the geocode
  /// when the caller already has the address and zone. Runs silently: no dialogs or snackbars,
  /// and nothing changes during a trip or when there is no saved location yet (first run and
  /// logged-out riders go through the access-location screen).
  Future<void> adoptCurrentPosition(LatLng latLng, {Address? resolved}) async {
    final Address? saved = getUserAddress();
    if(_adoptingPosition || saved?.latitude == null || saved?.longitude == null || _isTripInProgress()) {
      return;
    }
    if(Geolocator.distanceBetween(saved!.latitude!, saved.longitude!, latLng.latitude, latLng.longitude) <= _followRiderMeters) {
      return;
    }
    _adoptingPosition = true;
    try {
      Address? current = resolved;
      if(current == null) {
        final Response geoResponse = await locationServiceInterface.getAddressFromGeocode(latLng);
        final String? address = geoResponse.statusCode == 200 ? _formattedAddressOf(geoResponse)?.trim() : null;
        String? zoneId;
        if(_hasGeocodeZone(geoResponse)) {
          zoneId = _geocodeZoneIdOf(geoResponse);
        }else {
          final Response zoneResponse = await locationServiceInterface.getZone(latLng.latitude.toString(), latLng.longitude.toString());
          if(zoneResponse.statusCode == 200 && zoneResponse.body is Map && zoneResponse.body['data'] is Map) {
            zoneId = zoneResponse.body['data']['id']?.toString();
          }
        }
        if(address != null && address.isNotEmpty && zoneId != null) {
          current = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: address, zoneId: zoneId);
        }
      }
      if((current?.address?.trim().isEmpty ?? true) || (current?.zoneId?.isEmpty ?? true)) {
        return;
      }
      // The rider may have picked another location meanwhile; only replace the one compared.
      final Address? now = getUserAddress();
      if(now?.latitude != saved.latitude || now?.longitude != saved.longitude || _isTripInProgress()) {
        return;
      }
      final bool pickupWasSaved = fromAddress == null
          || (fromAddress?.latitude == saved.latitude && fromAddress?.longitude == saved.longitude);
      await saveUserAddress(current);
      _lastCurrentLocationAddress = current;
      if(pickupWasSaved) {
        setPickUp(current);
      }
      update();
    } catch (e) {
      if(kDebugMode) {
        print('follow rider location skipped: $e');
      }
    } finally {
      _adoptingPosition = false;
    }
  }

  bool _isTripInProgress() {
    if(!Get.isRegistered<RideController>()) {
      return false;
    }
    final String? status = Get.find<RideController>().tripDetails?.currentStatus;
    return status == AppConstants.pending || status == AppConstants.accepted
        || status == AppConstants.outForPickup || status == AppConstants.ongoing;
  }

  Future <void> saveUserAddress(Address? address) async {
    locationServiceInterface.saveUserAddress(address);
    if(_hasCoordinatesWithoutAddress(address)) {
      // The reverse geocode failed when this location was taken: retry it in the background.
      _addressRetryAttempt = 0;
      _scheduleAddressRetry();
    }
  }

  // Saved location without an address (first reverse geocode failed): short backoff retries.
  static const List<Duration> _addressRetryBackoff = [Duration(seconds: 3), Duration(seconds: 10), Duration(seconds: 30)];
  Timer? _addressRetryTimer;
  int _addressRetryAttempt = 0;
  bool _retryingAddress = false;

  bool _hasCoordinatesWithoutAddress(Address? address) {
    return address?.latitude != null && address?.longitude != null && (address?.address?.trim().isEmpty ?? true);
  }

  void _scheduleAddressRetry() {
    _addressRetryTimer?.cancel();
    if(_addressRetryAttempt < _addressRetryBackoff.length) {
      _addressRetryTimer = Timer(_addressRetryBackoff[_addressRetryAttempt++], retryMissingAddress);
    }
  }

  /// Reverse geocodes the saved location again when it has no address yet, then fills the
  /// home address line and an empty pickup field. Cheap to call often (e.g. when home or trip
  /// setup opens): does nothing once the address is known, one request at a time.
  Future<void> retryMissingAddress() async {
    final Address? saved = getUserAddress();
    if(_retryingAddress || !_hasCoordinatesWithoutAddress(saved)) {
      return;
    }
    _retryingAddress = true;
    _addressRetryTimer?.cancel();
    String? formattedAddress;
    try {
      final Response response = await locationServiceInterface.getAddressFromGeocode(LatLng(saved!.latitude!, saved.longitude!));
      formattedAddress = response.statusCode == 200 ? _formattedAddressOf(response)?.trim() : null;
    } catch (_) {}
    _retryingAddress = false;

    if(formattedAddress == null || formattedAddress.isEmpty) {
      _scheduleAddressRetry();
      return;
    }
    // The rider may have picked another location meanwhile; only fill the one geocoded.
    final Address? current = getUserAddress();
    if(current?.latitude != saved!.latitude || current?.longitude != saved.longitude || !_hasCoordinatesWithoutAddress(current)) {
      return;
    }
    current!.address = formattedAddress;
    await saveUserAddress(current);
    if(pickupLocationController.text.trim().isEmpty
        && (fromAddress == null || (fromAddress?.latitude == current.latitude && fromAddress?.longitude == current.longitude))) {
      setPickUp(current);
    }
    update();
  }

  Address? getUserAddress() {
    Address? address;
    if(locationServiceInterface.getUserAddress() != null) {
      address = Address.fromJson(jsonDecode(locationServiceInterface.getUserAddress()!));
    }
    return address;
  }

  Future<String> initAddressAddressFromGeocode(LatLng latLng) async {
    Response response = await locationServiceInterface.getAddressFromGeocode(latLng);
    return _applyInitialGeocode(response, latLng);
  }

  /// Sets the pickup field from a geocode-api reply (see [initAddressAddressFromGeocode]).
  String _applyInitialGeocode(Response response, LatLng latLng) {
    if(response.statusCode == 200) {
      final String? formattedAddress = _formattedAddressOf(response);
      if(formattedAddress != null) {
        _address = formattedAddress;
        pickupLocationController.text = _address;
        fromAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: _address);
      }
    }else {
      showCustomSnackBar(_responseErrorMessage(response));
    }
    update();
    return _address;
  }

  /// formatted_address of the first geocode result, or null when there is none.
  String? _formattedAddressOf(Response response) {
    final dynamic data = response.body is Map ? response.body['data'] : null;
    final dynamic results = data is Map ? data['results'] : null;
    if(results is List && results.isNotEmpty && results[0] is Map) {
      return results[0]['formatted_address']?.toString();
    }
    return null;
  }

  /// geocode-api returns the active zone at the point as `data.zone_id` (null outside every zone).
  /// Applies it like [getZone] does. Returns null when the reply has no `zone_id` key (older
  /// server or failed request), so the caller falls back to get-zone-id.
  ZoneResponseModel? _zoneFromGeocode(Response response) {
    if(!_hasGeocodeZone(response)) {
      return null;
    }
    final String? zoneId = _geocodeZoneIdOf(response);
    if(zoneId == null) {
      _inZone = false;
      return ZoneResponseModel(false, 'service_not_available_in_this_area'.tr, null);
    }
    _zoneID = zoneId;
    _inZone = true;
    return ZoneResponseModel(true, '', zoneId);
  }

  /// True when a successful geocode-api reply carries the `zone_id` key (its value may be null).
  bool _hasGeocodeZone(Response response) {
    final dynamic data = response.statusCode == 200 && response.body is Map ? response.body['data'] : null;
    return data is Map && data.containsKey('zone_id');
  }

  /// The zone id from a geocode-api reply, or null when the point is outside every zone.
  String? _geocodeZoneIdOf(Response response) {
    final String zoneId = response.body['data']['zone_id']?.toString() ?? '';
    return zoneId.isEmpty ? null : zoneId;
  }

  /// The zone id from a get-zone-id reply, or null when the point is outside every zone.
  String? _zoneIdOf(Response? response) {
    final dynamic data = response?.statusCode == 200 && response?.body is Map ? response!.body['data'] : null;
    final String zoneId = data is Map ? data['id']?.toString() ?? '' : '';
    return zoneId.isEmpty ? null : zoneId;
  }

  Future<String> getAddressFromGeocode(LatLng latLng) async {
    Response response = await locationServiceInterface.getAddressFromGeocode(latLng);
    if(response.statusCode == 200) {
      _address = response.body['data']['results'][0]['formatted_address'].toString();
    }else {
      showCustomSnackBar(_responseErrorMessage(response));
    }
    update();
    return _address;
  }

  /// First backend validation message if present, otherwise the raw body / status text.
  String _responseErrorMessage(Response response) {
    final dynamic body = response.body;
    if(body is Map && body['errors'] is List && (body['errors'] as List).isNotEmpty) {
      final dynamic first = (body['errors'] as List).first;
      if(first is Map && first['message'] != null) {
        return first['message'].toString();
      }
    }
    return response.bodyString ?? response.statusText ?? '';
  }

  /// Random RFC 4122 v4-style UUID (no extra dependency) used as the Places session token.
  String _generateSessionToken() {
    final math.Random random = math.Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final String hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<List<Suggestions>?> searchLocation(BuildContext context, String text, {LocationType type = LocationType.from, bool fromMap = false}) async {
    locationType = type;
    final int seq = ++_searchSeq;

    if(text.trim().isEmpty) {
      if(!fromMap) {
        setSearchResultShowHide(show: false);
      }
      return _predictionList?.data?.suggestions;
    }

    if(text.trim().length < _minSearchLength) {
      if(!fromMap) {
        setSearchResultShowHide(show: false);
      }
      return const <Suggestions>[];
    }

    if(!fromMap) {
      setSearchResultShowHide(show: true);
    }

    // Debounce: only the last keystroke within the window hits the backend.
    await Future.delayed(_searchDebounce);
    if(seq != _searchSeq) {
      return _predictionList?.data?.suggestions;
    }

    final DateTime now = DateTime.now();
    if(_placesSessionLastUsedAt != null && now.difference(_placesSessionLastUsedAt!) > _placesSessionIdleLimit) {
      _placesSessionToken = null;
    }
    _placesSessionToken ??= _generateSessionToken();
    _placesSessionLastUsedAt = now;
    // Bias the suggestions to where the rider is, when a position fix is known.
    final LatLng? near = (_position.latitude != 0 || _position.longitude != 0)
        ? LatLng(_position.latitude, _position.longitude) : null;
    Response response = await locationServiceInterface.searchLocation(text, sessionToken: _placesSessionToken, near: near);
    // Drop responses that were overtaken by a newer query or a selection.
    if(seq != _searchSeq) {
      return _predictionList?.data?.suggestions;
    }
    if (response.statusCode == 200) {
      _predictionList = PredictionModel.fromJson(response.body);
      update();
    }
    return _predictionList?.data?.suggestions;
  }

  Position _positionFrom(LatLng latLng) {
    return Position(
      latitude: latLng.latitude, longitude: latLng.longitude, timestamp: DateTime.now(),
      heading: 1, accuracy: 1, altitude: 1, speedAccuracy: 1, speed: 1,altitudeAccuracy: 1, headingAccuracy: 1,
    );
  }

  Future<void> updatePosition(LatLng? positionLatLng, bool fromAddressScreen, LocationType? type) async {
    if(!_updateAddAddressData || positionLatLng == null) {
      _updateAddAddressData = true;
      if(_pendingGeoLatLng == null) {
        _loading = false;
        update();
      }
      return;
    }

    // Skip tiny moves: reuse the in-flight request or the last resolved result.
    final LatLng? reference = _pendingGeoLatLng ?? _lastGeoLatLng;
    if(!fromAddressScreen && reference != null && Geolocator.distanceBetween(
      reference.latitude, reference.longitude, positionLatLng.latitude, positionLatLng.longitude,
    ) < _minGeoMoveMeters) {
      if(_pendingGeoLatLng != null) {
        _pickPosition = _positionFrom(positionLatLng);
        return;
      }
      if(_lastGeoLatLng != null && _lastGeoAddress.isNotEmpty) {
        _pickPosition = _positionFrom(positionLatLng);
        if(!fromAddressScreen) {
          _pickAddress = _lastGeoAddress;
          _pickAddressLatLng = positionLatLng;
        }
        _inZone = _lastGeoInZone;
        if(_lastGeoInZone) {
          _buttonDisabled = false;
        }
        _loading = false;
        update();
        return;
      }
    }

    final int seq = ++_geoSeq;
    // The camera settling on a just-searched place keeps the searched text; anything else is geocoded.
    final LatLng? searched = _searchPickLatLng;
    _searchPickLatLng = null;
    final bool changeAddress = searched == null || Geolocator.distanceBetween(
      searched.latitude, searched.longitude, positionLatLng.latitude, positionLatLng.longitude,
    ) > 5;
    _pendingGeoLatLng = positionLatLng;
    _loading = true;
    if (fromAddressScreen) {
      type == LocationType.from ? fromAddress :
      type == LocationType.to ? toAddress :
      type == LocationType.extraOne ? extraRouteOneController.text :
      type == LocationType.extraTwo ? extraRouteTwoController.text :
      _position = _positionFrom(positionLatLng);
    } else {
      _pickPosition = _positionFrom(positionLatLng);
    }
    update();

    await Future.delayed(_geoDebounce);
    if(seq != _geoSeq) {
      return;
    }

    try {
      // One call per pin: geocode-api also returns zone_id. get-zone-id is only called when the
      // address is not needed (picked from search) or the reply has no zone_id (older server).
      Response? geoResponse;
      if(changeAddress) {
        geoResponse = await locationServiceInterface.getAddressFromGeocode(LatLng(positionLatLng.latitude, positionLatLng.longitude));
      }
      final Response? zoneGeoResponse = geoResponse != null && _hasGeocodeZone(geoResponse) ? geoResponse : null;
      final Response? zoneResponse = zoneGeoResponse != null ? null
          : await locationServiceInterface.getZone(positionLatLng.latitude.toString(), positionLatLng.longitude.toString());
      // A newer pin position superseded this one; its own request will update the state.
      if(seq != _geoSeq) {
        return;
      }

      final String? zoneId = zoneGeoResponse != null ? _geocodeZoneIdOf(zoneGeoResponse) : _zoneIdOf(zoneResponse);
      if(zoneId != null) {
        _zoneID = zoneId;
        _inZone = true;
        _buttonDisabled = false;
      } else {
        _inZone = false;
      }

      String? resolved;
      if(geoResponse != null) {
        if(geoResponse.statusCode == 200) {
          resolved = _formattedAddressOf(geoResponse);
          _address = resolved ?? _address;
        } else {
          showCustomSnackBar(_responseErrorMessage(geoResponse));
        }
        if(!fromAddressScreen) {
          // Only text resolved for this exact point; no fallback to an older address.
          _pickAddress = resolved ?? '';
          _pickAddressLatLng = resolved != null ? positionLatLng : null;
        }
      } else if(!fromAddressScreen && _pickAddress.isNotEmpty) {
        // Kept the searched text (see _searchPickLatLng): it describes this point.
        _pickAddressLatLng = positionLatLng;
      }
      _lastGeoLatLng = positionLatLng;
      _lastGeoAddress = resolved ?? (geoResponse == null ? _pickAddress : '');
      _lastGeoInZone = _inZone;
      // ignore: empty_catches
    } catch (e) {}

    if(seq == _geoSeq) {
      _pendingGeoLatLng = null;
      _loading = false;
      update();
    }
  }

  Future<void> saveAddressAndNavigate(Address address, LocationType type) async {
    picking = true;
    update();

    setSearchResultShowHide(show: false);
    if(type == LocationType.accessLocation) {
      await saveUserAddress(address);
      Get.find<CategoryController>().getAllCategoryList();
      Get.find<BottomMenuController>().navigateToDashboard();
    }else {
      Get.back();
      if(type == LocationType.from) {
        pickupLocationController.text = address.address!;
        fromAddress = address;
      }else if(type == LocationType.to) {
        destinationLocationController.text = address.address!;
        toAddress = address;
      }else if(type == LocationType.extraOne) {
        extraRouteOneController.text = address.address!;
        extraRouteAddress = address;
      }else if(type == LocationType.extraTwo) {
        extraRouteTwoController.text = address.address!;
        extraRouteTwoAddress = address;
      }else if(type == LocationType.senderLocation) {
        Get.find<ParcelController>().senderAddressController.text = address.address!;
        parcelSenderAddress = address;
        Get.find<MapController>().showParcelAddressMarker(
          LatLng(address.latitude!, address.longitude!),
          isSender: true,
        );
      }else if(type == LocationType.receiverLocation) {
        Get.find<ParcelController>().receiverAddressController.text = address.address!;
        parcelReceiverAddress = address;
        Get.find<MapController>().showParcelAddressMarker(
          LatLng(address.latitude!, address.longitude!),
          isSender: false,
        );
      }else{
        addAddress = address;
        _pickAddress = address.address!;
        _pickAddressLatLng = LatLng(address.latitude!, address.longitude!);
        _pickPosition = Position(
            latitude: address.latitude!, longitude: address.longitude!,
            timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1,altitudeAccuracy: 1, headingAccuracy: 1
        );
      }
    }
    picking = false;
    update();
  }

  void setSenderAddress(Address? address) {
    Get.find<ParcelController>().senderAddressController.text = address?.address ?? '';
    parcelSenderAddress = address;
    if (address?.latitude != null && address?.longitude != null) {
      Get.find<MapController>().showParcelAddressMarker(
        LatLng(address!.latitude!, address.longitude!),
        isSender: true,
      );
    } else {
      Get.find<MapController>().clearParcelAddressMarkers();
    }
    update();
  }

  void setReceiverAddress(Address? address) {
    Get.find<ParcelController>().receiverAddressController.text = address?.address ?? '';
    parcelReceiverAddress = address;
    if (address?.latitude != null && address?.longitude != null) {
      Get.find<MapController>().showParcelAddressMarker(
        LatLng(address!.latitude!, address.longitude!),
        isSender: false,
      );
    } else {
      Get.find<MapController>().clearParcelAddressMarkers();
    }
    update();
  }

  void setSearchResultShowHide({bool show = false}){
    resultShow = show;
    update();
  }


  bool selecting = false;
  Future<Address?> setLocation(String placeID, String address, GoogleMapController? mapController, {LocationType type = LocationType.from, bool fromSearch = false}) async {
    // A selection ends the search: drop any autocomplete response still in flight.
    _searchSeq++;
    _loading = true;
    resultShow = false;
    selecting = true;
    update();
    LatLng latLng = const LatLng(0, 0);
    Address? selectedAddress;
    try {
      Response response = await locationServiceInterface.getPlaceDetails(placeID, sessionToken: _placesSessionToken);
      // The details call closes the Places session; the next search starts a new one.
      _placesSessionToken = null;
      _placesSessionLastUsedAt = null;
      if(response.statusCode == 200) {
        PlaceDetailsModel placeDetails = PlaceDetailsModel.fromJson(response.body);
        latLng = LatLng(placeDetails.data?.location?.latitude ?? 0, placeDetails.data?.location?.longitude ?? 0);

        ZoneResponseModel zoneResponse = await getZone(latLng.latitude.toString(), latLng.longitude.toString());
        if(zoneResponse.zoneId != null) {
          _predictionList = null;
          if(fromSearch){
            if(type == LocationType.from) {
              fromAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: address);
              pickupLocationController.text = address;
            }else if(type == LocationType.to) {
              toAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: address);
              destinationLocationController.text = address;
            }else if(type == LocationType.extraOne) {
              extraRouteAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: address);
              extraRouteOneController.text = address;
            }else if(type == LocationType.extraTwo) {
              extraRouteTwoAddress = Address(latitude: latLng.latitude, longitude: latLng.longitude, address: address);
              extraRouteTwoController.text = address;
            }
          }

          _pickPosition = Position(
              latitude: latLng.latitude, longitude: latLng.longitude,
              timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1, altitudeAccuracy: 1, headingAccuracy: 1);
          _pickAddress = address;
          _pickAddressLatLng = latLng;
          _searchPickLatLng = latLng;
          _lastGeoLatLng = latLng;
          _lastGeoAddress = address;
          _lastGeoInZone = true;
          if(mapController != null) {
            _animateCamera(mapController, CameraUpdate.newCameraPosition(CameraPosition(target: latLng, zoom: 16)));
          }
          selectedAddress = Address(
            latitude: pickPosition.latitude,
            longitude: pickPosition.longitude,
            addressLabel: 'others', address: pickAddress,
          );
        }else {
          showCustomSnackBar('service_not_available_in_this_area'.tr);
        }
      }
    } finally {
      _loading = false;
      selecting = false;
      update();
    }
    return selectedAddress;
  }

  void disableButton() {
    _buttonDisabled = true;
    _inZone = true;
    update();
  }


  Future<bool> checkPermission(Function onTap) async {
    LocationPermission permission = await Geolocator.checkPermission();
    if(permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if(permission == LocationPermission.denied) {
      showCustomSnackBar('you_have_to_allow'.tr);
    }else if(permission == LocationPermission.deniedForever && kIsWeb) {
      // Browsers have no app settings page to open: the rider re-allows it in the site settings.
      showCustomSnackBar('allow_location_in_browser'.tr);
    }else if(permission == LocationPermission.deniedForever) {
      Get.materialDialog(ConfirmationDialogWidget(description: 'you_denied_location_permission'.tr, onYesPressed: () async {
        Get.back();
        await Geolocator.openAppSettings();
      }, icon: Images.location), barrierDismissible: false);
    }else {
      onTap();
      return true;
    }
    return false;
  }

  void clearAddAddress(){
    addAddress = null;
  }

}