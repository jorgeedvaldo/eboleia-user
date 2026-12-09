import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/place_details_model.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/prediction_model.dart';

void main() {
  test('place details without types, errors or address components parse', () {
    final PlaceDetailsModel model = PlaceDetailsModel.fromJson({
      'response_code': 'default_200',
      'data': {'id': 'abc', 'formattedAddress': 'Dhaka', 'location': {'latitude': 23.8, 'longitude': 90.4},
        'addressComponents': [{'longText': 'Dhaka'}]},
    });
    expect(model.data?.location?.latitude, 23.8);
    expect(model.data?.types, isNull);
    expect(model.errors, isNull);
    expect(model.data?.addressComponents?.first.types, isNull);
  });

  test('predictions without types parse', () {
    final PredictionModel model = PredictionModel.fromJson({
      'data': {'suggestions': [{'placePrediction': {'placeId': 'p1', 'text': {'text': 'Gulshan'}}}]},
    });
    expect(model.data?.suggestions?.first.placePrediction?.placeId, 'p1');
    expect(model.data?.suggestions?.first.placePrediction?.types, isNull);
  });
}
