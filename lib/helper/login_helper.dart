import 'dart:async';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/auth/domain/enums/verification_from_enum.dart';
import 'package:ride_sharing_user_app/features/auth/screens/otp_log_in_screen.dart';
import 'package:ride_sharing_user_app/features/auth/screens/sign_in_screen.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/location/view/access_location_screen.dart';
import 'package:ride_sharing_user_app/features/maintainance_mode/maintainance_screen.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/screens/live_location_screen.dart';
import 'package:ride_sharing_user_app/features/onboard/screens/onboarding_screen.dart';
import 'package:ride_sharing_user_app/features/payment/controllers/payment_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/refund_request/controllers/refund_request_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/features/splash/domain/models/config_model.dart';
import 'package:ride_sharing_user_app/features/splash/screens/app_version_warning_screen.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/helper/firebase_helper.dart';
import 'package:ride_sharing_user_app/helper/notification_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/localization/language_selection_screen.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginHelper{

  /// Loads config (and, when logged in, the profile in parallel) and routes off the splash.
  /// Returns false when the config could not be loaded, so the splash can offer a retry.
  Future<bool> handleIncomingLinks(Map<String,dynamic>? notificationData) async{
    // Kept eager: the cancellation/refund reason lists and the add-fund dialog read these
    // lists without fetching them on demand.
    Get.find<TripController>().getRideCancellationReasonList();
    Get.find<TripController>().getParcelCancellationReasonList();
    Get.find<RefundRequestController>().getParcelRefundReasonList();
    Get.find<PaymentController>().getPaymentGetWayList();
    FirebaseHelper().subscribeFirebaseTopic();

    // handleError: false, so an expired token is not routed to login by ApiChecker before
    // the config (login options) is loaded; the 401 is handled once, below.
    final Future<Response>? profileFuture = Get.find<AuthController>().isLoggedIn()
        ? Get.find<ProfileController>().getProfileInfo(handleError: false) : null;

    final List<dynamic> results = await Future.wait<dynamic>([
      initDynamicLinks(),
      Get.find<ConfigController>().getConfigData(),
      if(profileFuture != null) profileFuture,
    ]);
    final String? path = results[0] as String?;
    final bool isConfigLoaded = results[1] as bool;
    final Response? profileResponse = profileFuture != null ? results[2] as Response : null;

    if(!isConfigLoaded) {
      return false;
    }
    // Other profile failures keep their usual message; a 401 is routed below.
    if(profileResponse != null && profileResponse.statusCode != 200 && profileResponse.statusCode != 401) {
      ApiChecker.checkApi(profileResponse);
    }

    if(_isForceUpdate(Get.find<ConfigController>().config)) {
      Get.offAll(()=> const AppVersionWarningScreen());
    }else if(profileResponse?.statusCode == 401) {
      Get.find<ConfigController>().removeSharedData();
      checkLoginMedium();
    }else if(path != null){
      Get.offAll(()=> LiveLocationScreen(trackingUrl: path));
    }else{
      route(notificationData, profileFuture: profileFuture);
    }
    return true;
  }

  Future<String?> initDynamicLinks() async {
    final appLinks = AppLinks();
    final uri = await appLinks.getInitialLink();
    String? path;
    // Only /locate-user/<id> links are tracking links. On web getInitialLink() returns the
    // page's own URL (e.g. "/"), which was opened as a tracking screen with no id.
    if (uri != null && uri.path.contains('locate-user') && uri.pathSegments.isNotEmpty
        && uri.pathSegments.last.isNotEmpty && uri.pathSegments.last != 'locate-user') {
      path = uri.path;
    }else{
      path = null;
    }
    return path;

  }

  bool _isForceUpdate(ConfigModel? config) {
    // dart:io Platform throws on web; the web build has no store version to enforce.
    double minimumVersion = kIsWeb ? 0
        : Platform.isAndroid
        ? config?.androidAppMinimumVersion ?? 0
        : Platform.isIOS
        ? config?.iosAppMinimumVersion ?? 0
        : 0;

    return minimumVersion > 0 && minimumVersion > AppConstants.appVersion;
  }

  void route(Map<String,dynamic>? notificationData, {Future<Response>? profileFuture}) async {

    if(Get.find<AuthController>().getUserToken().isNotEmpty){
      PusherHelper.initializePusher();
    }

    Future.delayed(const Duration(milliseconds: 100), () {
      if(Get.find<AuthController>().isLoggedIn()) {
        if(Get.find<LocalizationController>().haveLocalLanguageCode()){
          forLoginUserRoute(notificationData, profileFuture: profileFuture);
        }else{
          Get.offAll(()=> LanguageSelectionScreen(notificationData: notificationData));
        }

      }else{
        forNotLoginUserRoute(notificationData);
      }
    });

  }

  void forNotLoginUserRoute(Map<String,dynamic>? notificationData){
    if(Get.find<ConfigController>().config!.maintenanceMode != null &&
        Get.find<ConfigController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
        Get.find<ConfigController>().config!.maintenanceMode!.selectedMaintenanceSystem!.userApp == 1
    ){
      Get.offAll(() => const MaintenanceScreen());
    }else{
      if (Get.find<ConfigController>().showIntro()) {
        Get.offAll(() => OnBoardingScreen(notificationData: notificationData));

      }else {
        if(Get.find<LocalizationController>().haveLocalLanguageCode()){
          checkLoginMedium();

        }else{
          Get.offAll(()=> LanguageSelectionScreen(notificationData: notificationData));
        }

      }
    }
  }

  /// [profileFuture] is the profile request already started by the splash; when null
  /// (e.g. from the language screen) the profile is fetched here.
  void forLoginUserRoute(Map<String,dynamic>? notificationData, {Future<Response>? profileFuture}){
    if(notificationData != null) {
      // Profile, token and the finding-rider timer are needed by whatever screen the
      // notification opens (Pusher channel names use the profile id).
      profileFuture ?? Get.find<ProfileController>().getProfileInfo();
      _updateTokenIfChanged();
      Get.find<AuthController>().remainingFindingRideTime();
      NotificationHelper.notificationRouteCheck(notificationData, formSplash: true, userName: notificationData['user_name']);

    }else if(Get.find<LocationController>().getUserAddress() != null
        && Get.find<LocationController>().getUserAddress()!.address != null
        && Get.find<LocationController>().getUserAddress()!.address!.isNotEmpty) {

      (profileFuture ?? Get.find<ProfileController>().getProfileInfo()).then((value) {
        if(value.statusCode == 200) {
          _updateTokenIfChanged();
          Get.find<AuthController>().remainingFindingRideTime();
          Get.offAll(()=> const DashboardScreen());
        }else if(value.statusCode == 401) {
          checkLoginMedium();
        }else {
          // Home refetches the profile, so a failed profile call must not block the splash.
          Get.offAll(()=> const DashboardScreen());
        }
      });

    }else{
      Get.offAll(() => const AccessLocationScreen());
    }
  }

  static const String _lastSentFcmTokenKey = 'last_sent_fcm_token';

  /// Sends the FCM token only when it differs from the last one the server accepted.
  Future<void> _updateTokenIfChanged() async {
    String? currentToken;
    try {
      currentToken = await FirebaseMessaging.instance.getToken();
    } catch (_) {
      currentToken = null;
    }

    final SharedPreferences sharedPreferences = Get.find<SharedPreferences>();
    if(currentToken != null && currentToken == sharedPreferences.getString(_lastSentFcmTokenKey)) {
      return;
    }

    final Response? response = await Get.find<AuthController>().updateToken();
    if(currentToken != null && response?.statusCode == 200) {
      await sharedPreferences.setString(_lastSentFcmTokenKey, currentToken);
    }
  }

  static void checkLoginMedium(){
    final bool isManualLogin = (Get.find<ConfigController>().config?.customerLoginOptions?.manualLogin ?? false) ||
        (Get.find<ConfigController>().config?.customerLoginOptions?.socialMediaLogin ?? false);
    if(isManualLogin){
      Get.offAll(()=> const SignInScreen());
    }else{
      Get.offAll(()=> const OtpLoginScreen(from: VerificationForm.login));
    }
  }

}