import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/message/controllers/message_controller.dart';
import 'package:ride_sharing_user_app/features/message/screens/message_screen.dart';
import 'package:ride_sharing_user_app/features/my_level/controller/level_controller.dart';
import 'package:ride_sharing_user_app/features/my_level/widget/level_complete_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/my_offer/screens/my_offer_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/driver_request_dialog.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/payment/screens/review_screen.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/refer_and_earn/controllers/refer_and_earn_controller.dart';
import 'package:ride_sharing_user_app/features/refer_and_earn/screens/refer_and_earn_screen.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/settings/domain/html_enum_types.dart';
import 'package:ride_sharing_user_app/features/settings/screens/policy_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/features/wallet/screens/wallet_screen.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/main.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';

class NotificationHelper {
  static Future<void> initialize(FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    var androidInitialize = const AndroidInitializationSettings('notification_icon');
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationsSettings = InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    // Initialized once. Each notification carries its own data as the payload, so a tap
    // routes to that notification's target rather than the newest message's.
    await flutterLocalNotificationsPlugin.initialize(settings: initializationsSettings, onDidReceiveNotificationResponse: (NotificationResponse response) async {
      final Map<String, dynamic>? data = _decodePayload(response.payload);
      if(data != null) {
        notificationRouteCheck(data);
      }
    },
    onDidReceiveBackgroundNotificationResponse: myBackgroundMessageReceiver);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      ///Debug print
      customPrint('onMessage: ${message.data}');

      /// The socket may already have handled this change (same `event_id`, see the backend
      /// docs/realtime-contract.md): then no banner and no second handling. Otherwise it is
      /// handled below and recorded, so a late socket copy is skipped. Old pushes have no id.
      final String? eventId = PusherHelper.eventIdOf(message.data);
      if(!PusherHelper.markEventHandled(eventId)) {
        customPrint('onMessage: event $eventId already handled, skipped');
        return;
      }

      ///Check maintenance mode
      if(!(Get.find<ConfigController>().config!.maintenanceMode != null &&
          Get.find<ConfigController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
          Get.find<ConfigController>().config!.maintenanceMode!.selectedMaintenanceSystem!.userApp == 1) || Get.find<ConfigController>().haveOngoingRides()){

        ///Check Websocket Connection. A push with an `event_id` that the socket did not deliver
        ///(the server sends it only when no ack came back) is handled in full, as when offline.
        if (!PusherHelper.isConnected || eventId != null) {
          /// Pusher, FCM and resume can report the same trip event; apply each (trip, status) once.
          final String? tripStatus = _tripStatusOf(message.data);
          final bool isRepeatedTripEvent = tripStatus != null
              && !Get.find<RideController>().applyTripStatus(message.data['ride_request_id']?.toString(), tripStatus);

          if (isRepeatedTripEvent) {
            customPrint('onMessage: ${message.data['action']} already applied, skipped');

          } else if (message.data['action'] == 'driver_on_the_way') {
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
              if (value.statusCode != 200) {
                Get.find<RideController>().resetTripStatus(message.data['ride_request_id']?.toString(), PusherHelper.statusOutForPickup);
              }
              if (value.statusCode == 200) {
                if(message.data['type'] == AppConstants.parcel){
                  Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.acceptRider);
                  Get.find<RideController>().startLocationRecord();
                  Get.find<MapController>().notifyMapController();
                  Get.offAll(() => const MapScreen(fromScreen: MapScreenType.parcel));

                }else{
                  // MapScreen.onMapCreated starts location tracking for outForPickup.
                  Get.find<RideController>().updateRideCurrentState(RideState.outForPickup);
                  Get.find<MapController>().notifyMapController();
                  Get.offAll(() => const MapScreen(fromScreen: MapScreenType.splash));

                }
              }
            });

          } else if(message.data['action'] == "new_message"){
            Get.find<MessageController>().getConversation(message.data['type'], 1);

          } else if ((message.data['action'] == 'trip_started' || message.data['action'] == 'shared_trip_started') && message.data['type'] == 'ride_request') {
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);
            Get.find<SafetyAlertController>().checkDriverNeedSafety();
            Get.find<RideController>().updateRideCurrentState(RideState.ongoingRide);
            if(Get.currentRoute != '/MapScreen') {
              Get.to(() => const MapScreen(fromScreen: MapScreenType.splash));
            }else {
              Get.find<RideController>().startLocationRecord();
              Get.find<MapController>().notifyMapController();
            }

          } else if ((message.data['action'] == 'shared_passenger_found' || message.data['action'] == 'shared_passenger_cancel_trip' || message.data['action'] =='shared_passenger_pickup') && message.data['type'] == 'ride_request') {
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
              if(value.statusCode == 200) {
                Get.find<RideController>().refreshRouteIfRideActive(message.data['ride_request_id']);
              }
            });

          } else if (message.data['action'] == 'trip_started' && message.data['type'] == AppConstants.parcel) {
            Get.find<MapController>().setMarkersInitialPosition();
            Get.find<RideController>().remainingDistance(message.data['ride_request_id'], mapBound: true);
            Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.parcelOngoing);
            if(Get.find<RideController>().tripDetails == null ){
              Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
                if (value.statusCode == 200 && Get.find<RideController>().tripDetails?.parcelInformation?.payer == 'sender') {
                  Get.find<RideController>().getFinalFare(message.data['ride_request_id']).then((value) {
                    if (value.statusCode == 200) {
                      Get.find<MapController>().notifyMapController();
                      Get.off(() => const PaymentScreen(fromParcel: true,));
                    }
                  });

                }
              });

            }else{
              if (Get.find<RideController>().tripDetails?.parcelInformation?.payer == 'sender') {
                Get.find<RideController>().getFinalFare(message.data['ride_request_id']).then((value) {
                  if (value.statusCode == 200) {
                    Get.find<MapController>().notifyMapController();
                    Get.off(() => const PaymentScreen(fromParcel: true,));
                  }
                });
              }

            }

          } else if (message.data['action'] == 'payment_successful' || message.data['action'] == 'shared_trip_payment_successful') {
            if (PusherHelper.isOwnPaymentEcho(message.data)) {
              // This app made the payment and already navigated; nothing to do.
              customPrint('onMessage: own payment echo skipped');

            } else if (message.data['type'] == 'ride_request') {
              if(Get.currentRoute == '/ReviewScreen') {
                // paymentSubmit or the Pusher payment event already opened the review.
                Get.find<RideController>().tripDetails = null;
              }else if(Get.find<ConfigController>().config?.reviewStatus ?? false){
                Get.off(() => ReviewScreen(tripId: message.data['ride_request_id']));
                Get.find<RideController>().tripDetails = null;
              }else{
                Get.offAll(() => const DashboardScreen());
                Get.find<RideController>().tripDetails = null;
              }

            } else {
              Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((_){
                if(Get.find<RideController>().tripDetails?.parcelInformation?.payer == 'sender'){
                  Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.parcelOngoing);
                  Get.find<RideController>().startLocationRecord();
                  Get.offAll(() => const MapScreen(fromScreen: MapScreenType.parcel));
                }else{
                  Get.offAll(() => const DashboardScreen());
                  Get.find<RideController>().tripDetails = null;
                }
              });
            }

          } else if ((message.data['action'] == 'trip_completed' || message.data['action'] == 'shared_trip_completed') && message.data['type'] == 'ride_request') {
            Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
            // Closes the fare dialog on failure, retries once after 2 s, then offers Retry;
            // on success replaces MapScreen with PaymentScreen.
            PusherHelper.showFinalFareThenPayment(message.data['ride_request_id']);

          } else if (message.data['action'] == 'trip_completed' || message.data['action'] == 'parcel_completed') {
            Get.find<RideController>().clearRideDetails();
            if(message.data['action'] == 'trip_completed'){
              Get.offAll(const DashboardScreen());

            }else{
              if(Get.find<ConfigController>().config?.reviewStatus ?? false){
                Get.offAll(ReviewScreen(tripId: message.data['ride_request_id']));
              }else{
                Get.offAll(const DashboardScreen());
              }

            }

          } else if (message.data['action'] == 'trip_canceled' || message.data['action'] == 'shared_trip_canceled') {
            final RideController rideController = Get.find<RideController>();
            final String? canceledTripId = message.data['ride_request_id']?.toString();
            // Same as the Pusher cancel handler: only the trip on screen leaves to the dashboard.
            // Without an id the old behaviour is kept (treat it as the active trip).
            final bool isActiveTrip = canceledTripId == null
                || rideController.tripDetails?.id == canceledTripId || rideController.rideDetails?.id == canceledTripId;
            if (isActiveTrip) {
              rideController.stopLocationRecord();
              Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
              rideController.clearRideDetails();
              rideController.updateRideCurrentState(RideState.initial);
              Get.offAll(const DashboardScreen());
            } else {
              rideController.getRunningRideList();
              Get.find<ParcelController>().getRunningParcelList();
            }

          } else if (message.data['action'] == 'received_new_bid') {
            Get.find<RideController>().getBiddingList(message.data['ride_request_id'], 1).then((value) {
              if (value.statusCode == 200) {
                if(Get.find<RideController>().biddingList.length != 1 && Get.isDialogOpen == true) {
                  Get.back();
                }

                Get.materialDialog(
                    barrierDismissible: true,
                    barrierColor: Colors.black.withValues(alpha:0.5),
                    transitionDuration: const Duration(milliseconds: 500),
                    DriverRideRequestDialog(tripId: message.data['ride_request_id'])
                );
              }
            });

          }else if(message.data['action'] == 'level_up'){
            Get.find<LevelController>().getProfileLevelInfo();
            showDialog(
              context: Get.context!,
              barrierDismissible: false,
              builder: (_) => LevelCompleteDialogWidget(
                levelName: message.data['next_level'],
                rewardType: message.data['reward_type'],
                reward: message.data['reward_amount'],
              ),
            );

          }else if(message.data['action'] == 'driver_canceled_ride_request'){
            Get.find<RideController>().getBiddingList(message.data['ride_request_id'], 1).then((value) {
              if (value.statusCode == 200) {
                if(Get.find<RideController>().biddingList.isEmpty && Get.isDialogOpen!){
                  Get.back();
                }
              }
            });

          }else if(message.data['action'] == 'parcel_canceled'){
            Get.offAll(const DashboardScreen());

          }else if(message.data['action'] == 'parcel_returned'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);
            Get.find<ParcelController>().getRunningParcelList();

          }else if(message.data['action'] == 'referral_reward_received'){
            Get.find<ReferAndEarnController>().getEarningHistoryList(1);
            Get.find<ProfileController>().getProfileInfo(force: true);

          }else if(message.data['action'] == 'safety_problem_resolved'){
            Get.find<SafetyAlertController>().getSafetyAlertDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'trip_accepted'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'parcel_canceled_after_trip_started'){
            Get.offAll(const DashboardScreen());

          }else if(message.data['action'] == 'auto_arrival_notification_customer_message'){
            Get.find<RideController>().toggleShowDriverNearByTooltip(true);

          }else if(message.data['action'] == 'verify_driver_identity'){
            Get.find<RideController>().toggleShowDriverVerificationTooltip(true);

          }else if(message.data['action'] == 'searching_for_rider'){
            _whenNewAutoTripCreate(message);

          }

          ///Websocket connected and no `event_id` (older server or a push-only event):
          ///trip events are left to the socket handlers in PusherHelper.
        } else {
          if (message.data['action'] == 'received_new_bid') {
            Get.find<RideController>().getBiddingList(message.data['ride_request_id'], 1).then((value) {
              if (value.statusCode == 200) {
                if(Get.find<RideController>().biddingList.length != 1 && Get.isDialogOpen == true) {
                  Get.back();
                }
                Get.materialDialog(
                    barrierDismissible: true,
                    barrierColor: Colors.black.withValues(alpha:0.5),
                    transitionDuration: const Duration(milliseconds: 500),
                    DriverRideRequestDialog(tripId: message.data['ride_request_id'])
                );
              }
            });

          // shared_passenger_* is handled by the socket handler (PusherHelper) only (RT3).
          }else if(message.data['action'] == 'level_up'){
            Get.find<LevelController>().getProfileLevelInfo();
            showDialog(
              context: Get.context!,
              barrierDismissible: false,
              builder: (_) => LevelCompleteDialogWidget(
                levelName: message.data['next_level'],
                rewardType: message.data['reward_type'],
                reward: message.data['reward_amount'],
              ),
            );

          }else if(message.data['action'] == 'driver_canceled_ride_request'){
            Get.find<RideController>().getBiddingList(message.data['ride_request_id'], 1).then((value) {
              if (value.statusCode == 200) {
                /* if(Get.find<RideController>().biddingList.isEmpty && Get.isDialogOpen!){
                Get.back();
              }*/
              }
            });

          }else if(message.data['action'] == 'parcel_canceled'){
            Get.offAll(const DashboardScreen());

          }else if(message.data['action'] == 'parcel_returned'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);
            Get.find<ParcelController>().getRunningParcelList();

          }else if(message.data['action'] == 'referral_reward_received'){
            Get.find<ReferAndEarnController>().getEarningHistoryList(1);
            Get.find<ProfileController>().getProfileInfo(force: true);

          }else if(message.data['action'] == 'safety_problem_resolved'){
            Get.find<SafetyAlertController>().getSafetyAlertDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'trip_accepted'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'auto_arrival_notification_customer_message'){
            Get.find<RideController>().toggleShowDriverNearByTooltip(true);

          }else if(message.data['action'] == 'verify_driver_identity'){
            Get.find<RideController>().toggleShowDriverVerificationTooltip(true);

          }else if(message.data['action'] == 'searching_for_rider'){
            _whenNewAutoTripCreate(message);

          }

        }

        ///check for silent notification.
        if(!(message.data['type'] == 'maintenance_mode_on' || message.data['type'] == 'maintenance_mode_off')){
          if(message.data['status'] == '1'){
            NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, true);
          }
        }

      }

      if(message.data['type'] == 'maintenance_mode_on' || message.data['type'] == 'maintenance_mode_off'){
        Get.find<ConfigController>().getConfigData();
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      customPrint('onOpenApp: ${message.data}');
      notificationRouteCheck(message.data);

    });

  }

  /// Decodes a local-notification payload written by [showNotification]; null for any
  /// other payload (e.g. the location hint's plain-text payload).
  static Map<String, dynamic>? _decodePayload(String? payload) {
    if(payload == null || payload.isEmpty) {
      return null;
    }
    try {
      final dynamic decoded = jsonDecode(payload);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// Maps a trip-lifecycle FCM action to the status key shared with PusherHelper, or null
  /// when the action is not a trip status change.
  static String? _tripStatusOf(Map<String, dynamic> data) {
    switch (data['action']) {
      case 'driver_on_the_way':
        return PusherHelper.statusOutForPickup;
      case 'trip_started':
      case 'shared_trip_started':
        return PusherHelper.statusStarted;
      case 'payment_successful':
      case 'shared_trip_payment_successful':
        return PusherHelper.statusPaid;
      case 'trip_completed':
      case 'shared_trip_completed':
      case 'parcel_completed':
        return PusherHelper.statusCompleted;
      case 'trip_canceled':
      case 'shared_trip_canceled':
      case 'parcel_canceled':
      case 'parcel_canceled_after_trip_started':
        return PusherHelper.statusCancelled;
      default:
        return null;
    }
  }

  static Future<void> hintForBetterServiceLocationTurnOn({String? body}) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body ?? 'Quando viaja com a ${AppConstants.appName}, a sua localização é recolhida para recolhas mais rápidas e funcionalidades de segurança. Pode gerir as permissões nas definições do dispositivo.',
      htmlFormatBigText: true,
      contentTitle: 'Recolhas mais rápidas, viagens mais seguras',
      htmlFormatContentTitle: true,
    );
    var androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'hexaride', // channel id: keep, the manifest and pushes use it
      'eBoleia',
      channelDescription: 'progress channel description',
      styleInformation: bigTextStyleInformation,
      channelShowBadge: true,
      importance: Importance.max,
      priority: Priority.high,
      onlyAlertOnce: true,
      showProgress: false,
      color: const Color(0xFFFFC300),
    );
    var platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    flutterLocalNotificationsPlugin.show(
        id: 0,
        title: 'Recolhas mais rápidas, viagens mais seguras',
        body: body ?? 'Quando viaja com a ${AppConstants.appName}, a sua localização é recolhida para recolhas mais rápidas e funcionalidades de segurança. Pode gerir as permissões nas definições do dispositivo.',
        notificationDetails: platformChannelSpecifics,
        payload: 'item x'
    );
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln, bool data) async {
    String title = message.data['title'];
    String body = message.data['body'];
    // The whole data map is the payload, so a tap routes from this notification's own data.
    final String payload = jsonEncode(message.data);
    String? image = (message.data['image'] != null && message.data['image'].isNotEmpty) ?
    message.data['image'].startsWith('http') ?
    message.data['image'] :
    '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}' :
    null;

    try {
      await showBigPictureNotificationHiddenLargeIcon(title, body, payload, image, fln);
    } catch (e) {
      await showBigPictureNotificationHiddenLargeIcon(title, body, payload, null, fln);
      customPrint('Failed to show notification: ${e.toString()}');
    }
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String title, String body, String? payload, String? image, FlutterLocalNotificationsPlugin fln) async {
    String? largeIconPath;
    String? bigPicturePath;
    BigPictureStyleInformation? bigPictureStyleInformation;
    BigTextStyleInformation? bigTextStyleInformation;
    if (image != null && !GetPlatform.isWeb) {
      largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
      bigPicturePath = largeIconPath;
      bigPictureStyleInformation = BigPictureStyleInformation(
        FilePathAndroidBitmap(bigPicturePath),
        hideExpandedLargeIcon: true,
        contentTitle: title,
        htmlFormatContentTitle: true,
        summaryText: body,
        htmlFormatSummaryText: true,
      );
    } else {
      bigTextStyleInformation = BigTextStyleInformation(
        body,
        htmlFormatBigText: true,
        contentTitle: title,
        htmlFormatContentTitle: true,
      );
    }
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'hexaride', // channel id: keep, the manifest and pushes use it
      'eBoleia',
      priority: Priority.max,
      importance: Importance.max,
      playSound: true,
      largeIcon: largeIconPath != null ? FilePathAndroidBitmap(largeIconPath) : null,
      styleInformation: largeIconPath != null ? bigPictureStyleInformation : bigTextStyleInformation,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: 0, title: title, body: body, notificationDetails: platformChannelSpecifics, payload: payload);
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static void notificationRouteCheck(Map<String,dynamic> data, {bool formSplash = false , String? userName}){
    if (data['action'] == "new_message") {
      Get.find<MessageController>().getConversation(data['type'], 1);
      _toRoute(formSplash, MessageScreen(channelId: data['type'], tripId: data['ride_request_id'], userName: userName ?? data['user_name'], bookingId: data['booking_id']));

    }else if(data['action'] == 'driver_on_the_way'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if((data['action'] == 'trip_started' || data['action'] == 'shared_trip_started') && data['type'] == 'ride_request'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if((data['action'] == 'shared_passenger_found' || data['action'] == 'shared_passenger_cancel_trip' || data['action'] =='shared_passenger_pickup') && data['type'] == 'ride_request'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'trip_started' && data['type'] == AppConstants.parcel){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'payment_successful'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if((data['action'] == 'trip_completed' || data['action'] == 'shared_trip_completed') && data['type'] == 'ride_request'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'trip_completed' || data['action'] == 'parcel_completed'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'trip_canceled' || data['action'] == 'shared_trip_canceled'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'received_new_bid'){
      Get.find<RideController>().getRideDetails(data['ride_request_id']).then((value) {
        if(value.statusCode != 200) {
          _toDashboardIfFromSplash(formSplash);
          return;
        }
        if(Get.currentRoute != '/MapScreen'){
          Get.find<RideController>().updateRideCurrentState(RideState.findingRider);
          _toRoute(formSplash, const MapScreen(fromScreen: MapScreenType.ride));
        }
        Get.find<RideController>().getBiddingList(data['ride_request_id'], 1).then((value) async {
          if (value.statusCode == 200) {
            if(Get.isDialogOpen == true) {
              Get.back();
            }
            Get.materialDialog(
                barrierDismissible: true,
                barrierColor: Colors.black.withValues(alpha:0.5),
                transitionDuration: const Duration(milliseconds: 500),
                DriverRideRequestDialog(tripId: data['ride_request_id'])
            );
          }
        });
      });

    }else if(data['action'] == 'level_up'){
      Get.find<LevelController>().getProfileLevelInfo();

      if(formSplash) {
        _toRoute(formSplash, const DashboardScreen());
      }

      showDialog(
        context: Get.context!,
        barrierDismissible: false,
        builder: (_) => LevelCompleteDialogWidget(
          levelName: data['next_level'],
          rewardType: data['reward_type'],
          reward: data['reward_amount'],
        ),
      );

    }else if(data['action'] == 'privacy_policy_updated'){
      Get.find<ConfigController>().getConfigData().then((value){

        _toRoute(formSplash, PolicyScreen(
          htmlType: HtmlType.privacyPolicy,
          image: Get.find<ConfigController>().config?.privacyPolicy?.image??'',
        ));


      });

    }else if(data['action'] == 'legal_updated'){
      Get.find<ConfigController>().getConfigData().then((value){
        _toRoute(formSplash, PolicyScreen(
          htmlType: HtmlType.legal,
          image: Get.find<ConfigController>().config?.legal?.image??'',
        ));
      });

    }else if(data['action'] == 'terms_and_conditions_updated'){
      Get.find<ConfigController>().getConfigData().then((value){

        _toRoute(formSplash, PolicyScreen(
          htmlType: HtmlType.termsAndConditions,
          image: Get.find<ConfigController>().config?.termsAndConditions?.image??'',
        ));

      });

    }else if(data['action'] == 'referral_reward_received'){
      Get.find<ReferAndEarnController>().updateCurrentTabIndex(1);
      _toRoute(formSplash, const ReferAndEarnScreen());

    }else if(data['action'] == 'parcel_returned'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));

    }else if(data['action'] == 'someone_used_your_code'){
      _toRoute(formSplash, const ReferAndEarnScreen());

    }else if(data['action'] == 'refund_accepted'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));

    }else if(data['action'] == 'refund_denied'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));

    }else if(data['action'] == 'refunded_to_wallet'){
      _toRoute(formSplash, const WalletScreen());

    }else if(data['action'] == 'refunded_as_coupon'){
      _toRoute(formSplash,  MyOfferScreen(isCoupon: true));

    }else if(data['action'] == 'fund_added_by_admin'){
      _toRoute(formSplash, const WalletScreen());

    }else if(data['action'] == 'review_from_driver'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));

    }else if(data['action'] == 'withdraw_request_rejected'){
      _toRoute(formSplash, const WalletScreen());

    }else if(data['action'] == 'withdraw_request_reversed'){
      _toRoute(formSplash, const WalletScreen());

    }else if(data['action'] == 'safety_problem_resolved' && data['type'] == 'safety_alert'){
      notificationToRouteNavigate(data['ride_request_id'], formSplash);

    }else if(data['action'] == 'trip_accepted'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }else if(data['action'] == 'fund_added_digitally'){
      _toDashboardIfFromSplash(formSplash);

    }else{
      Get.find<BottomMenuController>().setTabIndex(0);
      Get.offAll(const DashboardScreen());
    }

  }

  static void notificationToRouteNavigate(String tripId, bool formSplash){
    Get.find<RideController>().getRideDetails(tripId).then((value) {
      final TripDetails? trip = Get.find<RideController>().tripDetails;

      // A failed request or a status with no screen of its own must still leave the splash.
      if(value.statusCode != 200 || trip == null) {
        _toDashboardIfFromSplash(formSplash);
        return;
      }

      final bool isParcel = trip.type == AppConstants.parcel;
      final String? status = trip.currentStatus;
      final bool isOnTheWay = isParcel
          ? (status == AppConstants.accepted || status == AppConstants.ongoing)
          : (status == AppConstants.outForPickup || status == AppConstants.ongoing);

      if(isOnTheWay) {
        if(Get.currentRoute != '/MapScreen') {
          if(isParcel) {
            Get.find<ParcelController>().updateParcelState(status == AppConstants.accepted
                ? ParcelDeliveryState.acceptRider : ParcelDeliveryState.parcelOngoing);
          }else {
            Get.find<RideController>().updateRideCurrentState(status == AppConstants.outForPickup
                ? RideState.outForPickup : RideState.ongoingRide);
          }
          _toRoute(formSplash, MapScreen(fromScreen: isParcel ? MapScreenType.parcel : MapScreenType.ride));
        }

      }else if(status == AppConstants.cancelled || (status == AppConstants.completed && trip.paymentStatus == AppConstants.paid)) {
        if(Get.currentRoute != '/TripDetailsScreen') {
          _toRoute(formSplash, TripDetailsScreen(tripId: tripId, fromNotification: true));
        }

      }else if(status == AppConstants.completed && trip.paymentStatus == AppConstants.unPaid) {
        if(Get.currentRoute != '/PaymentScreen') {
          Get.find<RideController>().getFinalFare(tripId).then((_) {
            _toRoute(formSplash, const PaymentScreen(fromParcel: false));
          });
        }

      }else {
        _toDashboardIfFromSplash(formSplash);
      }
    });

  }

  static void _toDashboardIfFromSplash(bool formSplash) {
    if(formSplash) {
      Get.offAll(() => const DashboardScreen());
    }
  }

  static Future _toRoute(bool formSplash, Widget page) async {
    if(formSplash) {
      await Get.offAll(() => page);

    }else {
     await Get.to(() => page);
    }
  }

}

Future<dynamic> myBackgroundMessageHandler(RemoteMessage remoteMessage) async {
  customPrint('onBackground: ${remoteMessage.data}');
  // var androidInitialize = new AndroidInitializationSettings('notification_icon');
  // var iOSInitialize = new IOSInitializationSettings();
  // var initializationsSettings = new InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
  // FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  // flutterLocalNotificationsPlugin.initialize(initializationsSettings);
  // NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, true);
}

Future<dynamic> myBackgroundMessageReceiver(NotificationResponse response) async {
  customPrint('onBackgroundClicked: ${response.payload}');

}

void _whenNewAutoTripCreate(RemoteMessage message){
  Get.find<AuthController>().saveFindingRideCreatedTime();
  Get.find<MapController>().initializeData();
  Get.find<RideController>().updateRideCurrentState(RideState.findingRider);
  PusherHelper().pusherDriverStatus(message.data['booking_id']);
  Get.find<RideController>().getRideDetails(message.data['new_trip_id'], isUpdate: false);
  Get.find<MapController>().setOwnCurrentLocation(LatLng(
      Get.find<LocationController>().fromAddress?.latitude ?? 0,
      Get.find<LocationController>().fromAddress?.longitude ?? 0
  ));

}

