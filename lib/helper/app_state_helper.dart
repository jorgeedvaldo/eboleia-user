import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Tells the server whether the app is on screen (backend docs/realtime-contract.md, section 1),
/// so it can skip the push for an event the socket already delivered:
/// - every request carries `X-App-State` (see [ApiClient.setAppForeground]);
/// - lifecycle changes are reported at once with `POST /api/user/app-state`;
/// - while a trip is tracked and the app is on screen, a request goes out at least every
///   [_heartbeatInterval], because the server forgets the foreground state after 45 s.
/// Every call is fire and forget. An older server answers 404, after which no more
/// app-state calls are made (the header alone is harmless).
class AppStateHelper with WidgetsBindingObserver {
  AppStateHelper._();
  static final AppStateHelper _instance = AppStateHelper._();

  static const String _stateResumed = 'resumed';
  static const String _statePaused = 'paused';
  static const String _stateForeground = 'foreground';
  static const int _httpNotFound = 404;

  static const Duration _heartbeatInterval = Duration(seconds: 30);
  /// How often the (local) heartbeat check runs; a request only goes out when needed.
  static const Duration _heartbeatCheck = Duration(seconds: 10);

  bool _started = false;
  bool _isForeground = true;
  bool _unsupported = false;
  Timer? _heartbeatTimer;

  /// Starts observing the app lifecycle. Safe to call more than once.
  static void start() {
    final AppStateHelper helper = _instance;
    if (helper._started) return;
    helper._started = true;
    WidgetsBinding.instance.addObserver(helper);

    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    helper._isForeground = state == null || state == AppLifecycleState.resumed;
    _apiClient?.setAppForeground(helper._isForeground);
    if (helper._isForeground) {
      helper._startHeartbeat();
    }
  }

  static ApiClient? get _apiClient => Get.isRegistered<ApiClient>() ? Get.find<ApiClient>() : null;

  static bool get _isLoggedIn {
    try {
      return Get.isRegistered<AuthController>() && Get.find<AuthController>().isLoggedIn();
    } catch (_) {
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Contract mapping: resumed -> resumed; inactive, paused, hidden, detached -> paused.
    final bool isForeground = state == AppLifecycleState.resumed;
    if (isForeground == _isForeground) return;
    _isForeground = isForeground;

    _apiClient?.setAppForeground(isForeground);
    _sendState(isForeground ? _stateResumed : _statePaused);
    if (isForeground) {
      _startHeartbeat();
    } else {
      _stopHeartbeat();
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer ??= Timer.periodic(_heartbeatCheck, (_) => _onHeartbeatCheck());
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// Sends a foreground heartbeat only while a trip is tracked over the socket and no other
  /// request went out in the last [_heartbeatInterval]. Nothing is sent when idle.
  void _onHeartbeatCheck() {
    if (_unsupported) {
      _stopHeartbeat();
      return;
    }
    if (!_isForeground || !PusherHelper.hasTrackedBookings) return;
    final DateTime? lastRequestAt = _apiClient?.lastRequestAt;
    if (lastRequestAt != null && DateTime.now().difference(lastRequestAt) < _heartbeatInterval) return;
    _sendState(_stateForeground);
  }

  Future<void> _sendState(String state) async {
    final ApiClient? apiClient = _apiClient;
    if (_unsupported || apiClient == null || !_isLoggedIn) return;
    try {
      final Response response = await apiClient.postData(AppConstants.appStateUri, {'state': state});
      if (response.statusCode == _httpNotFound) {
        _unsupported = true;
        _stopHeartbeat();
      }
    } catch (_) {}
  }
}
