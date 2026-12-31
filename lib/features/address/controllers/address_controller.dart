import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/address/domain/services/address_service_interface.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/location_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';


class AddressController extends GetxController implements GetxService {
  final AddressServiceInterface addressServiceInterface;
  AddressController({required this.addressServiceInterface});

  List<Address>? addressList;

  bool isLoading = false;
  int? _currentIndex = 0;
  int? get currentIndex => _currentIndex;

  List<AddressTypeModel> addressTypeList = [
    AddressTypeModel('home', Images.homeIcon),
    AddressTypeModel('office', Images.workIcon),
    AddressTypeModel('others', Images.otherIcon),
    ];

  int _selectAddressIndex = 0;

  int get selectAddressIndex => _selectAddressIndex;
  String  selectAddress = 'home';

  void updateAddressIndex(int index, bool notify) {
    _selectAddressIndex = index;
    selectAddress = addressTypeList[_selectAddressIndex].title;
    if(notify) {
      update();
    }
  }

  Future<void> addNewAddress(Address address, {bool updateAddress = false}) async {
    isLoading = true;
    update();
    Response response;
    if(updateAddress){
      response = await addressServiceInterface.update(address);
    }else{
      response = await addressServiceInterface.add(address);
    }
    if(response.statusCode == 200) {
      getAddressList(1);
      Get.back();
      isLoading = false;
      Get.find<LocationController>().clearAddAddress();
      showCustomSnackBar(updateAddress ?'address_updated_successfully'.tr : 'address_added_successfully'.tr, isError: false);
    }else{
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();

  }

  Future<void> getAddressList(int offset) async {
    isLoading = true;

    Response? response = await addressServiceInterface.getList(offset : offset);
    if(response!.statusCode == 200 && response.body['data'] != null){
      addressList = [];
      isLoading = false;
      addressList!.addAll(AddressModel.fromJson(response.body).data!);
    }else{
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();

  }

  Future<void> deleteAddress(String addressId) async {
    isLoading = true;
    update();
    Response? response = await addressServiceInterface.delete(addressId);
    if(response!.statusCode == 200){
      Get.back();
      isLoading = false;
      getAddressList(1);
      showCustomSnackBar('address_deleted_successfully'.tr, isError: false);
    }else{
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();

  }

  void setCurrentIndex(int index, bool notify) {
    _currentIndex = index;
    if(notify) {
      update();
    }
  }

  // store-live-location: sent at most once per [_lastLocationInterval], and only when the rider
  // moved more than [_lastLocationMinDistance] metres since the last successful send.
  static const Duration _lastLocationInterval = Duration(seconds: 60);
  static const double _lastLocationMinDistance = 50;
  Timer? _timer;
  bool _isLastLocationBusy = false;
  bool _resumeLastLocationOnForeground = false;
  Position? _lastSentPosition;
  _LastLocationLifecycleObserver? _lifecycleObserver;

  @override
  void onInit() {
    super.onInit();
    _lifecycleObserver = _LastLocationLifecycleObserver(this);
    WidgetsBinding.instance.addObserver(_lifecycleObserver!);
  }

  @override
  void onClose() {
    stopLastLocationUpdates();
    if(_lifecycleObserver != null) {
      WidgetsBinding.instance.removeObserver(_lifecycleObserver!);
    }
    super.onClose();
  }

  /// Starts the periodic store-live-location sync. Safe to call repeatedly: a running timer is kept.
  void updateLastLocation(){
    if(_timer?.isActive ?? false) {
      return;
    }
    _sendLastLocation();
    _timer = Timer.periodic(_lastLocationInterval, (timer) => _sendLastLocation());
  }

  void stopLastLocationUpdates({bool resetLastSent = true}) {
    _timer?.cancel();
    _timer = null;
    if(resetLastSent) {
      _lastSentPosition = null;
    }
  }

  void _onAppLifecycleChanged(AppLifecycleState state) {
    if(state == AppLifecycleState.paused) {
      _resumeLastLocationOnForeground = _timer?.isActive ?? false;
      stopLastLocationUpdates(resetLastSent: false);
    }else if(state == AppLifecycleState.resumed && _resumeLastLocationOnForeground) {
      _resumeLastLocationOnForeground = false;
      updateLastLocation();
    }
  }

  Future<void> _sendLastLocation() async {
    if(_isLastLocationBusy) {
      return;
    }
    if(!Get.find<AuthController>().isLoggedIn()) {
      stopLastLocationUpdates();
      return;
    }
    _isLastLocationBusy = true;
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if(permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }
      if(!await Geolocator.isLocationServiceEnabled()) {
        return;
      }
      Position location = await LocationHelper.currentPosition(
        accuracy: LocationAccuracy.medium, timeLimit: const Duration(seconds: 15),
      );
      // Keep the saved location (home address line, default pickup) with the rider as they move.
      Get.find<LocationController>().adoptCurrentPosition(LatLng(location.latitude, location.longitude));
      if(_lastSentPosition != null && Geolocator.distanceBetween(
        _lastSentPosition!.latitude, _lastSentPosition!.longitude, location.latitude, location.longitude,
      ) <= _lastLocationMinDistance) {
        return;
      }
      Response response = await addressServiceInterface.updateLastLocation(
        location.latitude.toString(), location.longitude.toString(), Get.find<LocationController>().zoneID ?? '',
        heading: location.heading, speed: location.speed, recordedAt: location.timestamp,
      );
      if(response.statusCode == 200) {
        _lastSentPosition = location;
      }
    } catch (e) {
      if (kDebugMode) {
        print('store-live-location skipped: $e');
      }
    } finally {
      _isLastLocationBusy = false;
    }
  }

}


class _LastLocationLifecycleObserver with WidgetsBindingObserver {
  final AddressController controller;
  _LastLocationLifecycleObserver(this.controller);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    controller._onAppLifecycleChanged(state);
  }
}


class AddressTypeModel{
  final String title;
  final String icon;

  AddressTypeModel(this.title, this.icon);
}