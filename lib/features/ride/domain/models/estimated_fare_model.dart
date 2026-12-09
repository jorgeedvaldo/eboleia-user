class EstimatedFareModel {
  String? responseCode;
  String? message;
  List<FareModel>? data;


  EstimatedFareModel(
      {this.responseCode,
        this.message,
        this.data,
       });

  EstimatedFareModel.fromJson(Map<String, dynamic> json) {
    responseCode = json['response_code']?.toString();
    message = json['message']?.toString();
    final dynamic body = json['data'];
    if (body is Map && body['fares'] is List) {
      // Compact shape (response_shape=compact): each route once, fares without encoded_polyline.
      // Each fare gets its route's polyline back by drive_mode, so the rest of the app is unchanged.
      final Map<String, String> polylineByDriveMode = <String, String>{};
      if (body['routes'] is List) {
        for (final dynamic route in body['routes']) {
          if (route is Map && route['drive_mode'] != null && route['encoded_polyline'] != null) {
            polylineByDriveMode[route['drive_mode'].toString()] = route['encoded_polyline'].toString();
          }
        }
      }
      data = <FareModel>[];
      for (final dynamic v in body['fares']) {
        final FareModel fare = FareModel.fromJson(Map<String, dynamic>.from(v));
        fare.polyline ??= polylineByDriveMode[fare.driveMode]
            ?? (polylineByDriveMode.length == 1 ? polylineByDriveMode.values.first : null);
        data!.add(fare);
      }
    } else if (body is List) {
      // Older servers: a plain list, each fare with its own encoded_polyline.
      data = <FareModel>[];
      for (final dynamic v in body) {
        data!.add(FareModel.fromJson(Map<String, dynamic>.from(v)));
      }
    }

  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['response_code'] = responseCode;
    data['message'] = message;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }

    return data;
  }
}

class FareModel {
  String? id;
  String? zoneId;
  String? vehicleCategoryId;
  String? vehicleCategoryType;
  double? baseFare;
  double? baseFarePerKm;
  double? fare;
  String? estimatedDistance;
  String? estimatedDuration;
  double? estimatedFare;
  double? discountFare;
  double? discountAmount;
  bool?   couponApplicable;
  String? requestType;
  String? polyline;
  /// Google drive mode of this fare's route (e.g. DRIVE, TWO_WHEELER); links a compact estimate fare to its route.
  String? driveMode;
  String? areaId;
  double? extraEstimatedFare;
  double? extraDiscountFare;
  double? extraDiscountAmount;
  double? extraReturnFee;
  double? extraCancellationFee;
  double? extraFareAmount;
  double? extraFareFee;
  String? extraFareReason;
  double? surgeMultiplier;
  double? regularRideFare;
  double? extraRegularRideFare;


  FareModel(
      {this.id,
        this.zoneId,
        this.vehicleCategoryId,
        this.vehicleCategoryType,
        this.baseFare,
        this.baseFarePerKm,
        this.fare,
        this.estimatedDistance,
        this.estimatedDuration,
        this.estimatedFare,
        this.requestType,
        this.polyline,
        this.driveMode,
        this.areaId,
        this.discountAmount,
        this.couponApplicable,
        this.discountFare,
        this.extraCancellationFee,
        this.extraDiscountAmount,
        this.extraDiscountFare,
        this.extraEstimatedFare,
        this.extraFareAmount,
        this.extraFareFee,
        this.extraFareReason,
        this.extraReturnFee,
        this.surgeMultiplier,
        this.regularRideFare,
        this.extraRegularRideFare
      });

  FareModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    zoneId = json['zone_id']?.toString();
    vehicleCategoryId = json['vehicle_category_id']?.toString();
    vehicleCategoryType = json['vehicle_category_type']?.toString();
    baseFare = double.tryParse(json['base_fare'].toString());
    baseFarePerKm = double.tryParse(json['base_fare_per_km'].toString());
    fare = double.tryParse(json['fare'].toString());
    estimatedDistance = json['estimated_distance'].toString();
    estimatedDuration = json['estimated_duration'].toString();
    estimatedFare = double.tryParse(json['estimated_fare'].toString());
    requestType = json['request type']?.toString();
    polyline = json['encoded_polyline']?.toString();
    driveMode = json['drive_mode']?.toString();
    areaId = json['area_id']?.toString();
    discountAmount = double.tryParse(json['discount_amount'].toString());
    couponApplicable = json['coupon_applicable'] != null ? (bool.tryParse(json['coupon_applicable'].toString()) ?? (json['coupon_applicable'].toString() == '1')) : null;
    discountFare = double.tryParse(json['discount_fare'].toString());
    extraEstimatedFare = double.tryParse(json['extra_estimated_fare'].toString());
    extraDiscountFare = double.tryParse(json['extra_discount_fare'].toString());
    extraDiscountAmount = double.tryParse(json['extra_discount_amount'].toString());
    extraReturnFee = double.tryParse(json['extra_return_fee'].toString());
    extraCancellationFee = double.tryParse(json['extra_cancellation_fee'].toString());
    extraFareAmount = double.tryParse(json['extra_fare_amount'].toString());
    extraFareFee = double.tryParse(json['extra_fare_fee'].toString());
    extraFareReason = json['extra_fare_reason']?.toString();
    surgeMultiplier = double.tryParse(json['surge_multiplier'].toString());
    regularRideFare = double.tryParse(json['regular_fare'].toString());
    extraRegularRideFare = double.tryParse(json['extra_regular_fare'].toString());
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['zone_id'] = zoneId;
    data['vehicle_category_id'] = vehicleCategoryId;
    data['base_fare'] = baseFare;
    data['base_fare_per_km'] = baseFarePerKm;
    data['fare'] = fare;
    data['estimated_distance'] = estimatedDistance;
    data['estimated_duration'] = estimatedDuration;
    data['estimated_fare'] = estimatedFare;
    data['request type'] = requestType;
    data['encoded_polyline'] = polyline;
    data['area_id'] = areaId;
    return data;
  }
}
