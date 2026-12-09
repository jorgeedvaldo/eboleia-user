class RemainingDistanceModel {
  double? distance;
  String? distanceText;
  String? duration;
  int? durationSec;
  String? durationInTraffic;
  int? durationInTrafficSec;
  String? status;
  String? driveMode;
  String? encodedPolyline;
  NextStop? nextStop;
  /// Shared rides: the stops before (and including) this passenger's own stop, in visit order.
  List<RouteStop>? stops;

  RemainingDistanceModel(
      {this.distance,
        this.distanceText,
        this.duration,
        this.durationSec,
        this.status,
        this.driveMode,
        this.encodedPolyline,
        this.durationInTraffic,
        this.durationInTrafficSec,
        this.nextStop
      });

  RemainingDistanceModel.fromJson(Map<String, dynamic> json) {
    distance = double.tryParse(json['distance'].toString());
    distanceText = json['distance_text'];
    duration = json['duration'];
    durationSec = int.tryParse(json['duration_sec'].toString());
    status = json['status'];
    driveMode = json['drive_mode'];
    encodedPolyline = json['encoded_polyline'];
    durationInTraffic = json['duration_in_traffic'];
    durationInTrafficSec = int.tryParse(json['duration_in_traffic_sec'].toString());
    nextStop = json['next_stop'] != null ? NextStop.fromJson(json['next_stop']) : null;
    if(json['stops'] is List) {
      stops = <RouteStop>[];
      for(final dynamic stop in json['stops']) {
        if(stop is Map<String, dynamic>) {
          stops!.add(RouteStop.fromJson(stop));
        }
      }
    }
  }
}

/// One stop on the shared route (get-routes `stops[]`).
class RouteStop {
  /// 'pickup', 'drop' or 'midway_stop'.
  String? kind;
  /// True for this passenger's own stop.
  bool isMine = true;
  double? distance;
  int? durationSec;

  RouteStop.fromJson(Map<String, dynamic> json) {
    kind = json['kind']?.toString();
    isMine = !(json['is_mine'] == false || json['is_mine'] == 0 || json['is_mine'] == '0' || json['is_mine'] == 'false');
    distance = double.tryParse('${json['distance']}');
    durationSec = int.tryParse('${json['duration_sec']}');
  }
}

class NextStop {
  String? label;
  double? distance;
  String? distanceText;
  String? duration;
  int? durationSec;
  String? durationInTraffic;
  int? durationInTrafficSec;

  NextStop({
    this.label,
    this.distance,
    this.distanceText,
    this.duration,
    this.durationSec,
    this.durationInTraffic,
    this.durationInTrafficSec
  });

  NextStop.fromJson(Map<String, dynamic> json) {
    label = json['label'];
    distance = double.tryParse('${json['distance']}');
    distanceText = json['distance_text'];
    duration = json['duration'];
    durationSec = json['duration_sec'];
    durationInTraffic = json['duration_in_traffic'];
    durationInTrafficSec = json['duration_in_traffic_sec'];
  }
}
