import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/payment/screens/payment_screen.dart';
import 'package:ride_sharing_user_app/features/payment/screens/review_screen.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/widgets/confirmation_trip_dialog.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

class PusherHelper {
  static PusherChannelsClient? pusherClient;
  static StreamSubscription<PusherChannelsClientLifeCycleState>? _lifecycleSubscription;

  /// Every booking asked to be tracked. Subscribed as soon as the socket is connected,
  /// and re-subscribed after every reconnect.
  static final Set<String> _bookingIds = <String>{};

  /// Event subscriptions and the channel per booking, so a finished booking can be torn down.
  static final Map<String, List<StreamSubscription<ChannelReadEvent>>> _bookingSubscriptions =
      <String, List<StreamSubscription<ChannelReadEvent>>>{};
  static final Map<String, PrivateChannel> _bookingChannels = <String, PrivateChannel>{};

  /// Called every time the socket reaches establishedConnection (after the queued
  /// bookings are subscribed), so other channels on [pusherClient] can re-subscribe.
  static final List<VoidCallback> _onConnectedListeners = <VoidCallback>[];

  static void addOnConnectedListener(VoidCallback listener) {
    if(!_onConnectedListeners.contains(listener)) {
      _onConnectedListeners.add(listener);
    }
  }

  static void removeOnConnectedListener(VoidCallback listener) {
    _onConnectedListeners.remove(listener);
  }

  static const String _connected = 'Connected';
  static const String _disconnected = 'Disconnected';
  static const String _rideRequestType = 'ride_request';
  static const int _httpOk = 200;
  static const String _paidByCustomer = 'customer';

  /// Status keys passed to [RideController.applyTripStatus]. The FCM handlers in
  /// NotificationHelper use the same keys so one trip event is only applied once.
  static const String statusAccepted = 'accepted';
  /// The driver is on the way (`out_for_pickup` / FCM `driver_on_the_way`); kept apart from
  /// [statusAccepted] so the two transitions never suppress each other.
  static const String statusOutForPickup = 'out_for_pickup';
  static const String statusStarted = 'started';
  static const String statusCancelled = 'cancelled';
  static const String statusCompleted = 'completed';
  static const String statusPaid = 'paid';

  static const String _driverTripAccepted = 'driver-trip-accepted';
  static const String _driverTripStarted = 'driver-trip-started';
  static const String _driverTripCancelled = 'driver-trip-cancelled';
  static const String _driverTripCompleted = 'driver-trip-completed';
  static const String _driverPaymentReceived = 'driver-payment-received';
  /// Plain event name (no booking/user suffix); payload: trip_id, booking_id, latitude,
  /// longitude, heading, speed, recorded_at (ISO 8601).
  static const String _driverLocationUpdated = 'driver-location-updated';
  static const String _sharedTripPassengerJoined = 'shared-trip-passenger-joined';
  static const String _sharedTripPassengerCancelled = 'shared-trip-passenger-cancelled';
  static const String _sharedTripPassengerPickedUp = 'shared-trip-passenger-picked-up';

  static ConfigController get _configController => Get.find<ConfigController>();
  static RideController get _rideController => Get.find<RideController>();
  static MapController get _mapController => Get.find<MapController>();
  static ParcelController get _parcelController => Get.find<ParcelController>();
  static SafetyAlertController get _safetyAlertController => Get.find<SafetyAlertController>();

  // ---------------------------------------------------------------------------
  // Handled event ids and acks (backend docs/realtime-contract.md, sections 2, 3 and 6)
  // ---------------------------------------------------------------------------

  /// The same server change can reach the app over the socket and again as an FCM push with the
  /// same `event_id`. The most recent ids are kept (LRU, bounded in size and age) so each change
  /// is handled once.
  static final LinkedHashMap<String, DateTime> _handledEventIds = LinkedHashMap<String, DateTime>();
  static const int _handledEventIdsLimit = 200;
  static const Duration _handledEventIdTtl = Duration(minutes: 10);

  /// Socket acks are sent in batches: the ids handled within this window go in one request.
  static const Duration _ackDebounce = Duration(milliseconds: 300);
  static const int _ackBatchLimit = 50;
  static final List<String> _pendingAcks = <String>[];
  static Timer? _ackTimer;
  static final RegExp _uuidPattern = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  /// The `event_id` of a payload, or null when it has none (older servers, location updates).
  static String? eventIdOf(Map<String, dynamic> data) {
    final String eventId = data['event_id']?.toString().trim() ?? '';
    return eventId.isEmpty ? null : eventId;
  }

  /// True when [eventId] was already handled (over the socket or as a push) in the last minutes.
  static bool isEventHandled(String? eventId) {
    if (eventId == null || eventId.isEmpty) return false;
    final DateTime? handledAt = _handledEventIds[eventId];
    if (handledAt == null) return false;
    if (DateTime.now().difference(handledAt) > _handledEventIdTtl) {
      _handledEventIds.remove(eventId);
      return false;
    }
    return true;
  }

  /// Records [eventId] as handled. Returns false when it already was, so the caller skips it.
  static bool markEventHandled(String? eventId) {
    if (eventId == null || eventId.isEmpty) return true;
    if (isEventHandled(eventId)) return false;
    _handledEventIds.remove(eventId);
    _handledEventIds[eventId] = DateTime.now();
    while (_handledEventIds.length > _handledEventIdsLimit) {
      _handledEventIds.remove(_handledEventIds.keys.first);
    }
    return true;
  }

  /// Tells the server the socket event [eventId] was handled, so it does not send the fallback
  /// push (it waits about 3 s). Batched and fire and forget: a lost ack only means the push
  /// still arrives, and it is then dropped by [isEventHandled].
  static void ackEvent(String? eventId) {
    if (eventId == null || !_uuidPattern.hasMatch(eventId) || _pendingAcks.contains(eventId)) return;
    _pendingAcks.add(eventId);
    _ackTimer ??= Timer(_ackDebounce, _flushAcks);
  }

  static void _flushAcks() {
    _ackTimer = null;
    if (_pendingAcks.isEmpty) return;
    final List<String> eventIds = List<String>.of(_pendingAcks);
    _pendingAcks.clear();
    if (!Get.isRegistered<ApiClient>()) return;
    final ApiClient apiClient = Get.find<ApiClient>();
    for (int start = 0; start < eventIds.length; start += _ackBatchLimit) {
      final int end = start + _ackBatchLimit < eventIds.length ? start + _ackBatchLimit : eventIds.length;
      apiClient.postData(AppConstants.realtimeAckUri, {'event_ids': eventIds.sublist(start, end)});
    }
  }

  /// Runs a booking socket event once per `event_id` and acks it. Events without an id
  /// (older servers, live location) are passed through as before.
  static void _dispatchBookingEvent(
    ChannelReadEvent event,
    String bookingId,
    void Function(ChannelReadEvent event, String bookingId) onEvent,
  ) {
    // Cheap check first: live location updates (every few seconds) carry no id.
    final String? eventId = (event.data?.contains('event_id') ?? false) ? eventIdOf(_decode(event)) : null;
    if (!markEventHandled(eventId)) return;
    onEvent(event, bookingId);
    ackEvent(eventId);
  }

  // ---------------------------------------------------------------------------
  // Connection
  // ---------------------------------------------------------------------------

  /// Creates the socket client. Any previous client is disposed first, so repeated calls
  /// (login, OTP, returning from live tracking) never leave an orphan socket. Queued
  /// bookings are kept and re-subscribed on the new connection.
  static Future<void> initializePusher() async {
    final config = _configController.config!;

    // Synchronous up to connect(), so overlapping calls cannot interleave their setup.
    _disposeClient();

    final options = PusherChannelsOptions.fromHost(
      host: config.webSocketUrl ?? '',
      scheme: config.websocketScheme == 'https' ? 'wss' : 'ws',
      key: config.webSocketKey ?? '',
      port: int.parse(config.webSocketPort ?? '6001'),
    );

    final PusherChannelsClient client = PusherChannelsClient.websocket(
      options: options,
      connectionErrorHandler: (exception, trace, refresh) async {
        _configController.setPusherStatus(_disconnected);
        refresh();
      },
    );

    // Listen before connecting so the first `establishedConnection` is not missed.
    // Only an established connection counts as connected; every other state is disconnected.
    pusherClient = client;
    _lifecycleSubscription = client.lifecycleStream.listen((state) {
      if (state == PusherChannelsClientLifeCycleState.establishedConnection) {
        _configController.setPusherStatus(_connected);
        _subscribeQueuedBookings();
        for (final listener in List<VoidCallback>.of(_onConnectedListeners)) {
          listener();
        }
      } else {
        _configController.setPusherStatus(_disconnected);
      }
    });

    // A later initializePusher call may already have replaced this client.
    if (!client.isDisposed) {
      await client.connect();
    }
  }

  /// Cancels the lifecycle listener and every booking subscription, then disposes the
  /// client. Channels belong to the client, so they are dropped with it; [_bookingIds]
  /// is kept for the next connection.
  static void _disposeClient() {
    _lifecycleSubscription?.cancel();
    _lifecycleSubscription = null;

    for (final subscriptions in _bookingSubscriptions.values) {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    }
    _bookingSubscriptions.clear();
    _bookingChannels.clear();

    final PusherChannelsClient? oldClient = pusherClient;
    pusherClient = null;
    if (oldClient != null && !oldClient.isDisposed) {
      oldClient.dispose();
      // The cancelled listener cannot report it, so mark the old socket as gone here.
      _configController.setPusherStatus(_disconnected);
    }
  }

  /// Logout: disposes the socket and forgets every queued booking and subscription.
  static void reset() {
    _disposeClient();
    _bookingIds.clear();
    _bookingSubscriptions.clear();
    _bookingChannels.clear();
    _handledEventIds.clear();
    _ackTimer?.cancel();
    _ackTimer = null;
    _pendingAcks.clear();
  }

  /// Subscribes every queued booking. Channels from an earlier connection are
  /// re-subscribed, because a reconnect drops the server-side subscriptions.
  static void _subscribeQueuedBookings() {
    for (final bookingId in _bookingIds.toList()) {
      _subscribeBooking(bookingId, resubscribe: true);
    }
  }

  /// Subscribes the queued bookings that are not subscribed yet (e.g. they were queued
  /// before the profile, and so the user id, was loaded). Does nothing unless connected.
  static void subscribeQueuedBookings() {
    if (!_hasConnectionStatus || pusherClient == null) return;
    for (final bookingId in _bookingIds.toList()) {
      _subscribeBooking(bookingId);
    }
  }

  // ---------------------------------------------------------------------------
  // Channel subscriptions
  // ---------------------------------------------------------------------------

  static bool get _hasConnectionStatus => Get.find<ConfigController>().pusherConnectionStatus == _connected;

  /// True while the socket connection is established.
  static bool get isConnected => _hasConnectionStatus;

  /// True while at least one booking (a trip in progress) is tracked over the socket.
  static bool get hasTrackedBookings => _bookingIds.isNotEmpty;

  /// Queues [bookingId] and subscribes its channels now when connected, otherwise
  /// as soon as the connection is established.
  void pusherDriverStatus(String bookingId) {
    _bookingIds.add(bookingId);

    if (_hasConnectionStatus && pusherClient != null) {
      _subscribeBooking(bookingId);
    }
  }

  /// Subscribes the booking's channel once. When it already exists it does nothing,
  /// unless [resubscribe] is set (after a reconnect), which re-subscribes it.
  ///
  /// Every rider trip event of a booking arrives on one channel,
  /// `private-customer-trip.{bookingId}.{userId}`, under the same event names as the older
  /// per-event channels (B3). Needs a server that broadcasts on that channel.
  static void _subscribeBooking(String bookingId, {bool resubscribe = false}) {
    final client = pusherClient;
    if (client == null) return;

    final existingChannel = _bookingChannels[bookingId];
    if (existingChannel != null) {
      if (resubscribe) {
        existingChannel.subscribeIfNotUnsubscribed();
      }
      return;
    }

    // The channel name ends in the user id. Without it the channel would be cached as a
    // `.null` channel, so the booking stays queued until the profile loads.
    final userId = Get.find<ProfileController>().profileModel?.data?.id;
    if (userId == null) return;
    final suffix = '$bookingId.$userId';
    final channel = client.privateChannel(
      'private-customer-trip.$suffix',
      authorizationDelegate: authorizationDelegate(),
    );
    final subscriptions = <StreamSubscription<ChannelReadEvent>>[];

    void listen(String eventName, void Function(ChannelReadEvent event, String bookingId) onEvent) {
      subscriptions.add(channel.bind(eventName).listen((event) => _dispatchBookingEvent(event, bookingId, onEvent)));
    }

    listen('$_driverTripAccepted.$suffix', _onTripAccepted);
    // The driver's live position uses a plain event name.
    listen(_driverLocationUpdated, _onDriverLocationUpdated);
    listen('$_driverTripStarted.$suffix', _onTripStarted);
    listen('$_driverTripCancelled.$suffix', _onTripCancelled);
    listen('$_driverTripCompleted.$suffix', _onTripCompleted);
    listen('$_driverPaymentReceived.$suffix', _onPaymentReceived);
    listen('$_sharedTripPassengerJoined.$suffix', _onSharedTripPassengerChanged);
    listen('$_sharedTripPassengerCancelled.$suffix', _onSharedTripPassengerChanged);
    listen('$_sharedTripPassengerPickedUp.$suffix', _onSharedTripPassengerChanged);
    channel.subscribe();

    _bookingChannels[bookingId] = channel;
    _bookingSubscriptions[bookingId] = subscriptions;
  }

  /// Stops tracking a finished booking: cancels its event subscriptions, unsubscribes
  /// its channel and removes it from the re-subscribe queue.
  static void _releaseBooking(String bookingId) {
    _bookingIds.remove(bookingId);

    for (final subscription in _bookingSubscriptions.remove(bookingId) ?? const <StreamSubscription<ChannelReadEvent>>[]) {
      subscription.cancel();
    }
    _bookingChannels.remove(bookingId)?.unsubscribe();
  }

  /// Unsubscribes a channel created on [pusherClient] outside the booking registry
  /// (e.g. the trip chat channel). Does nothing when there is no client.
  static void unsubscribeChannel(String channelName) {
    final client = pusherClient;
    if (client == null || client.isDisposed) return;
    client.privateChannel(channelName, authorizationDelegate: authorizationDelegate()).unsubscribe();
  }

  /// `<api base url>/broadcasting/auth` (Laravel `Broadcast::routes`). Built from the
  /// API base URL, not the websocket host, so a port or sub-folder deploy keeps working.
  static String get authorizationEndpoint {
    final base = AppConstants.baseUrl.endsWith('/')
        ? AppConstants.baseUrl.substring(0, AppConstants.baseUrl.length - 1)
        : AppConstants.baseUrl;
    return '$base/broadcasting/auth';
  }

  /// Private-channel authorization for [pusherClient]. Public so other channels on the
  /// same client (e.g. the trip chat) authorize the same way.
  static EndpointAuthorizableChannelTokenAuthorizationDelegate<PrivateChannelAuthorizationData> authorizationDelegate() {
    return EndpointAuthorizableChannelTokenAuthorizationDelegate.forPrivateChannel(
      authorizationEndpoint: Uri.parse(authorizationEndpoint),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer ${Get.find<AuthController>().getUserToken()}',
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'PUT, GET, POST, DELETE, OPTIONS',
      },
    );
  }

  static Map<String, dynamic> _decode(ChannelReadEvent event) {
    try {
      final decoded = jsonDecode(event.data ?? '');
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static String? _tripIdOf(Map<String, dynamic> data) => data['id']?.toString();

  /// Payment events carry `paid_by` ('customer' or 'driver'). 'customer' means this app made
  /// the payment and has already moved on, so the event must not navigate again.
  /// Shared with the FCM payment handler.
  static bool isOwnPaymentEcho(Map<String, dynamic> data) => data['paid_by']?.toString() == _paidByCustomer;

  /// True when [tripId] is the trip the user is currently following.
  static bool _isActiveTrip(String? tripId) {
    if (tripId == null) return false;
    return _rideController.tripDetails?.id == tripId || _rideController.rideDetails?.id == tripId;
  }

  /// An event for a booking that is not on screen: refresh the running lists and
  /// tell the user, but never navigate.
  static void _onOtherTripEvent(Map<String, dynamic> data, String statusLabel) {
    _rideController.getRunningRideList();
    _parcelController.getRunningParcelList();
    final String subject = data['type'] == AppConstants.parcel ? 'parcel'.tr : 'trip'.tr;
    showCustomSnackBar('$subject: $statusLabel', isError: false);
  }

  // ---------------------------------------------------------------------------
  // Driver trip event handlers
  // ---------------------------------------------------------------------------

  static Future<void> _onTripAccepted(ChannelReadEvent event, String bookingId) async {
    final data = _decode(event);
    final tripId = _tripIdOf(data);
    if (tripId == null) return;

    if (!_isActiveTrip(tripId)) {
      _onOtherTripEvent(data, 'accepted'.tr);
      return;
    }
    // The payload's status, when sent, tells an out-for-pickup event from a plain accept.
    final String statusKey = data['current_status'] == AppConstants.outForPickup ? statusOutForPickup : statusAccepted;
    if (!_rideController.applyTripStatus(tripId, statusKey)) return;

    final isParcel = data['type'] == AppConstants.parcel;

    final response = await _rideController.getRideDetails(tripId);
    if (response.statusCode != _httpOk) {
      _rideController.resetTripStatus(tripId, statusKey);
      return;
    }

    if (isParcel) {
      _parcelController.updateParcelState(ParcelDeliveryState.acceptRider);
      // MapScreen.onMapCreated only starts tracking for non-searching ride states,
      // so the parcel flow keeps starting it here.
      _rideController.startLocationRecord();
    } else {
      // MapScreen.onMapCreated starts tracking for outForPickup, so no call here.
      _rideController.updateRideCurrentState(RideState.outForPickup);
    }
    _mapController.notifyMapController();
    Get.offAll(() => MapScreen(fromScreen: isParcel ? MapScreenType.parcel : MapScreenType.splash));
  }

  static Future<void> _onTripStarted(ChannelReadEvent event, String bookingId) async {
    final data = _decode(event);
    final tripId = _tripIdOf(data);
    if (tripId == null) return;

    if (!_isActiveTrip(tripId)) {
      _onOtherTripEvent(data, 'ongoing'.tr);
      return;
    }
    if (!_rideController.applyTripStatus(tripId, statusStarted)) return;

    if (data['type'] == AppConstants.parcel) {
      _rideController.startLocationRecord();
      await _onParcelTripStarted(tripId);
    } else {
      _rideController.getRideDetails(tripId);
      _rideController.updateRideCurrentState(RideState.ongoingRide);
      _safetyAlertController.checkDriverNeedSafety();
      if (Get.currentRoute != '/MapScreen') {
        // MapScreen.onMapCreated starts tracking for ongoingRide.
        Get.to(() => const MapScreen(fromScreen: MapScreenType.splash));
      } else {
        _rideController.startLocationRecord();
        _mapController.notifyMapController();
      }
    }
  }

  /// A parcel trip only moves to the payment screen when the sender pays.
  static Future<void> _onParcelTripStarted(String tripId) async {
    _mapController.setMarkersInitialPosition();
    _parcelController.updateParcelState(ParcelDeliveryState.parcelOngoing);

    if (_rideController.tripDetails == null) {
      final response = await _rideController.getRideDetails(tripId);
      if (response.statusCode != _httpOk) {
        _rideController.resetTripStatus(tripId, statusStarted);
        return;
      }
    }
    if (_rideController.tripDetails?.parcelInformation?.payer != AppConstants.sender) return;

    final response = await _rideController.getFinalFare(tripId);
    if (response.statusCode == _httpOk) {
      _mapController.notifyMapController();
      Get.off(() => const PaymentScreen(fromParcel: true));
    } else {
      // Let the next started report (FCM or resume) open the payment again.
      _rideController.resetTripStatus(tripId, statusStarted);
    }
  }

  static void _onTripCancelled(ChannelReadEvent event, String bookingId) {
    final data = _decode(event);
    final tripId = _tripIdOf(data);

    // A cancelled booking sends no further events.
    _releaseBooking(bookingId);

    // An unreadable payload keeps the old behaviour (treat it as the active trip).
    if (tripId != null && !_isActiveTrip(tripId)) {
      _onOtherTripEvent(data, 'cancelled'.tr);
      return;
    }
    if (!_rideController.applyTripStatus(tripId, statusCancelled)) return;

    _rideController.stopLocationRecord();
    _safetyAlertController.cancelDriverNeedSafetyStream();
    _rideController.clearRideDetails();
    _rideController.updateRideCurrentState(RideState.initial);
    _goToDashboard();
  }

  static Future<void> _onTripCompleted(ChannelReadEvent event, String bookingId) async {
    final data = _decode(event);
    final tripId = _tripIdOf(data);
    if (tripId == null) return;

    // A completed parcel is finished. A completed ride still waits for its
    // payment-received event, so its channels are released on payment instead.
    if (data['type'] == AppConstants.parcel) {
      _releaseBooking(bookingId);
    }

    if (!_isActiveTrip(tripId)) {
      _onOtherTripEvent(data, 'completed'.tr);
      return;
    }
    if (!_rideController.applyTripStatus(tripId, statusCompleted)) return;

    if (data['type'] == AppConstants.parcel) {
      _rideController.clearRideDetails();
      _goToReviewOrDashboard(tripId);
      return;
    }

    await showFinalFareThenPayment(tripId);
  }

  /// Shows the "calculating fare" dialog, loads the final fare and replaces the
  /// current screen (MapScreen) with PaymentScreen. On failure the dialog is closed,
  /// the fare is retried once after 2 s, and then a Retry action is offered.
  /// Shared by the Pusher and FCM trip-completed paths.
  static Future<void> showFinalFareThenPayment(String tripId, {bool autoRetry = true}) async {
    Get.materialDialog(const ConfirmationTripDialog(isStartedTrip: false), barrierDismissible: false);

    final response = await _rideController.getFinalFare(tripId);
    if (Get.isDialogOpen == true) Get.back();

    if (response.statusCode == _httpOk) {
      // A Retry after a reset (below) marks the event as applied again.
      _rideController.applyTripStatus(tripId, statusCompleted);
      _rideController.updateRideCurrentState(RideState.completeRide);
      _mapController.notifyMapController();
      _rideController.stopLocationRecord();
      _safetyAlertController.cancelDriverNeedSafetyStream();
      Get.off(() => const PaymentScreen());
      return;
    }

    if (autoRetry) {
      await Future.delayed(const Duration(seconds: 2));
      await showFinalFareThenPayment(tripId, autoRetry: false);
      return;
    }

    // The fare failed for good: let the next completed report (FCM or resume) try again.
    // Retry still works, because it does not go through applyTripStatus.
    _rideController.resetTripStatus(tripId, statusCompleted);
    _showRetrySnackBar(() => showFinalFareThenPayment(tripId, autoRetry: false));
  }

  static void _showRetrySnackBar(VoidCallback onRetry) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    Get.showSnackbar(GetSnackBar(
      message: 'something_went_wrong_please_try_again'.tr,
      dismissDirection: DismissDirection.horizontal,
      margin: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      borderRadius: Dimensions.paddingSizeSmall,
      mainButton: TextButton(
        onPressed: () {
          if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
          onRetry();
        },
        child: Text('retry'.tr),
      ),
    ));
  }

  static Future<void> _onPaymentReceived(ChannelReadEvent event, String bookingId) async {
    final data = _decode(event);
    final tripId = _tripIdOf(data);
    if (tripId == null) return;

    // A paid ride is finished. A parcel may still be ongoing (sender pays), so it is
    // released below only when it is not.
    if (data['type'] == _rideRequestType) {
      _releaseBooking(bookingId);
    }

    // The rider paid in this app: paymentSubmit / DigitalPaymentScreen already navigated,
    // so this is only the server's echo of our own payment.
    if (isOwnPaymentEcho(data)) return;

    if (!_isActiveTrip(tripId)) {
      _onOtherTripEvent(data, 'paid'.tr);
      return;
    }
    if (!_rideController.applyTripStatus(tripId, statusPaid)) return;

    if (data['type'] == _rideRequestType) {
      _goToReviewOrDashboard(tripId);
      _rideController.tripDetails = null;
      return;
    }

    // Parcel trip: if the receiver paid, the sender may still owe the parcel fare.
    await _rideController.getRideDetails(tripId);

    if (_rideController.tripDetails?.parcelInformation?.payer == AppConstants.sender) {
      _parcelController.updateParcelState(ParcelDeliveryState.parcelOngoing);
      _rideController.startLocationRecord();
      Get.offAll(() => const MapScreen(fromScreen: MapScreenType.parcel));
    } else {
      _releaseBooking(bookingId);
      _goToDashboard();
      _rideController.tripDetails = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Driver live location
  // ---------------------------------------------------------------------------

  /// Moves the car for the trip on screen. Positions for any other booking are ignored.
  static void _onDriverLocationUpdated(ChannelReadEvent event, String bookingId) {
    final data = _decode(event);
    final trip = _rideController.tripDetails;
    if (trip == null) return;

    final String? tripId = data['trip_id']?.toString();
    final bool isActiveBooking = (trip.bookingId != null && trip.bookingId == bookingId)
        || (tripId != null && trip.id == tripId);
    if (!isActiveBooking) return;

    final double? latitude = double.tryParse('${data['latitude']}');
    final double? longitude = double.tryParse('${data['longitude']}');
    if (latitude == null || longitude == null) return;

    _rideController.onDriverLiveLocation(
      LatLng(latitude, longitude),
      heading: double.tryParse('${data['heading']}'),
      speed: double.tryParse('${data['speed']}'),
      recordedAt: DateTime.tryParse('${data['recorded_at']}'),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared trip event handlers
  // ---------------------------------------------------------------------------

  static Future<void> _onSharedTripPassengerChanged(ChannelReadEvent event, String bookingId) async {
    final tripId = _tripIdOf(_decode(event));
    if (tripId == null) return;

    // Loading another trip's details would overwrite the active trip.
    if (!_isActiveTrip(tripId)) {
      _rideController.getRunningRideList();
      return;
    }

    final response = await _rideController.getRideDetails(tripId);
    if (response.statusCode == _httpOk) {
      _rideController.refreshRouteIfRideActive(tripId);
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  static void _goToDashboard() => Get.offAll(() => const DashboardScreen());

  static void _goToReviewOrDashboard(String tripId) {
    // paymentSubmit or the FCM payment event may already have opened the review.
    if (Get.currentRoute == '/ReviewScreen') return;

    if (_configController.config?.reviewStatus ?? false) {
      Get.off(() => ReviewScreen(tripId: tripId));
    } else {
      _goToDashboard();
    }
  }
}
