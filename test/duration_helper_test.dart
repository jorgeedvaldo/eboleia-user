import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/duration_helper.dart';

void main() {
  setUpAll(() {
    Get.addTranslations({'en_US': {'less_than_one_min': '< 1 min', 'duration_min': 'min', 'duration_hour': 'h'}});
    Get.locale = const Locale('en', 'US');
  });

  test('server minute strings read naturally', () {
    expect(DurationHelper.fromText('0.58 min'), '< 1 min');
    expect(DurationHelper.fromText('2.40 min'), '2 min');
    expect(DurationHelper.fromText('65.20 min'), '1 h 5 min');
    expect(DurationHelper.fromText('120.00 min'), '2 h');
    expect(DurationHelper.fromText('1,234.50 min'), '20 h 35 min');
    expect(DurationHelper.fromText('soon'), 'soon');
  });

  test('seconds', () {
    expect(DurationHelper.fromSeconds(30), '< 1 min');
    expect(DurationHelper.fromSeconds(600), '10 min');
  });
}
