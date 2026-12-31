import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// One-shot position fixes that behave the same on mobile and on the web.
///
/// On the web, `geolocator_web` passes `timeLimit` to the browser in microseconds instead of
/// milliseconds (a 10 s limit becomes almost 3 h), so a slow GPS fix never timed out there and
/// the fallback never ran. The limit is therefore enforced here, in Dart, on every platform.
class LocationHelper {
  LocationHelper._();

  /// Browser fixes up to this age are reused, so returning to the app answers at once.
  static const Duration _webMaximumAge = Duration(seconds: 30);

  /// A single fix with [accuracy], failing with a [TimeoutException] after [timeLimit].
  static Future<Position> currentPosition({
    LocationAccuracy accuracy = LocationAccuracy.high,
    Duration timeLimit = const Duration(seconds: 10),
  }) {
    final LocationSettings settings = kIsWeb
        ? WebSettings(accuracy: accuracy, maximumAge: _webMaximumAge)
        : LocationSettings(accuracy: accuracy, timeLimit: timeLimit);
    return Geolocator.getCurrentPosition(locationSettings: settings).timeout(timeLimit);
  }

  /// A high-accuracy fix; when none arrives in time (GPS off, indoors), the last known position
  /// on mobile, or a quick network-based fix on the web, where there is no last known position.
  static Future<Position> currentPositionWithFallback({Duration timeLimit = const Duration(seconds: 10)}) async {
    try {
      return await currentPosition(timeLimit: timeLimit);
    } catch (e) {
      if(kIsWeb) {
        return await currentPosition(accuracy: LocationAccuracy.low, timeLimit: timeLimit);
      }
      final Position? lastKnown = await Geolocator.getLastKnownPosition();
      if(lastKnown != null) {
        return lastKnown;
      }
      rethrow;
    }
  }
}
