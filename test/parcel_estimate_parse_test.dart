import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/features/parcel/domain/models/parcel_estimated_fare_model.dart';

void main() {
  test('dev server parcel estimate parses (ints, "request type", fare rows)', () {
    final Map<String, dynamic> json = jsonDecode(File('test/fixtures/parcel_estimate_dev.json').readAsStringSync());
    final ParcelEstimatedFare estimate = ParcelEstimatedFare.fromJson(json);
    final ParcelFare data = estimate.data!;
    expect(data.estimatedFare, 693);
    expect(data.returnFee, 126);
    expect(data.cancellationFee, 189);
    expect(data.estimatedDistance, 10.6);
    expect(data.requestType, 'parcel');
    expect(data.fare!.single.fare, 50);
    expect(data.extraFareReason, ' heavy traffic');
    expect(data.encodedPolyline, isNotEmpty);
  });

  test('ids sent as numbers and missing lists still parse', () {
    final ParcelEstimatedFare estimate = ParcelEstimatedFare.fromJson({
      'response_code': 'default_200',
      'data': {'id': 12, 'zone_id': 3, 'estimated_fare': 100, 'estimated_distance': 2, 'request type': 'parcel', 'fare': null},
    });
    expect(estimate.data!.id, '12');
    expect(estimate.data!.estimatedFare, 100);
    expect(estimate.data!.fare, isNull);
  });
}
