import 'dart:async';

import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/helper/maps/maps_availability.dart';
import 'package:ride_sharing_user_app/features/splash/domain/models/config_model.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/splash/domain/services/config_service_interface.dart';

class ConfigController extends GetxController implements GetxService {
  final ConfigServiceInterface configServiceInterface;
  ConfigController({required this.configServiceInterface});

  ConfigModel? _config;

  ConfigModel? get config => _config;

  bool isShowToolTips = true;
  bool loading = false;

  Future<bool> getConfigData({bool reload= false}) async {
    bool isSuccess = false;
    loading = true;
    update();
    Response response = await configServiceInterface.getConfigData();
    try {
      if(response.statusCode == 200 && response.body is Map) {
        _config = ConfigModel.fromJson(response.body);
        // Web needs the Maps JavaScript API on the page: load it with the backend's key, or the
        // app's own key while the backend has none.
        final String? backendKey = _config?.mapApiKey;
        MapsAvailability.ensureLoaded(backendKey != null && backendKey.trim().isNotEmpty ? backendKey : AppConstants.googleMapsApiKey);
        isSuccess = true;
      }else {
        ApiChecker.checkApi(response);
      }
    } catch (_) {
      isSuccess = false;
    } finally {
      // Always clear the loader, even if parsing or the error handler fails.
      loading = false;
      update();
    }
    return isSuccess;

  }

  Future<bool> initSharedData() {
    return configServiceInterface.initSharedData();
  }

  Future<bool> removeSharedData() {
    return configServiceInterface.removeSharedData();
  }

  bool showIntro() {
    return configServiceInterface.showIntro()!;

  }
  void disableIntro() {
    configServiceInterface.disableIntro();
  }


  String? _pusherConnectionStatus;
  String? get pusherConnectionStatus => _pusherConnectionStatus;

  void setPusherStatus(String? connection){
    _pusherConnectionStatus = connection;
  }

  bool haveOngoingRides() {
    return configServiceInterface.haveOngoingRides();
  }

  void saveOngoingRides(bool value) {
    return configServiceInterface.saveOngoingRides(value);
  }

  void hideToolTips(){
    isShowToolTips = false;
  }

}