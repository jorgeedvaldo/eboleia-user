import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Web: google_maps_flutter needs the Google Maps JavaScript API on the page
/// (window.google.maps). Without it the map widget throws while building.
bool isGoogleMapsLoaded() {
  final JSObject? google = globalContext['google'] as JSObject?;
  return google != null && google.has('maps');
}

Completer<bool>? _loading;

/// Adds the Maps JavaScript API script with [apiKey] (once). Completes with true when loaded.
Future<bool> loadGoogleMapsScript(String apiKey) {
  if (isGoogleMapsLoaded()) return Future.value(true);
  if (_loading != null) return _loading!.future;
  final Completer<bool> completer = _loading = Completer<bool>();

  final JSObject document = globalContext['document'] as JSObject;
  final JSObject script = document.callMethod<JSObject>('createElement'.toJS, 'script'.toJS);
  script['src'] = 'https://maps.googleapis.com/maps/api/js?key=${Uri.encodeQueryComponent(apiKey)}&libraries=places,drawing,geometry'.toJS;
  script['async'] = true.toJS;
  script['onload'] = (() { if (!completer.isCompleted) completer.complete(isGoogleMapsLoaded()); }).toJS;
  script['onerror'] = (() { _loading = null; if (!completer.isCompleted) completer.complete(false); }).toJS;
  (document['head'] as JSObject).callMethod<JSAny?>('appendChild'.toJS, script);
  return completer.future;
}
