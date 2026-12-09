import 'package:get/get.dart';

/// Turns server durations ('0.58 min', '65.20 min', seconds) into what a rider reads:
/// '< 1 min', '2 min', '1 h 5 min'.
class DurationHelper {
  DurationHelper._();

  /// Minutes from a server string such as '12.34 min' or '1,234.50 min'; null when there is no number.
  static double? parseMinutes(String? text) {
    if (text == null) return null;
    final Match? match = RegExp(r'\d[\d,]*(\.\d+)?').firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', ''));
  }

  static String fromMinutes(num? minutes) {
    if (minutes == null || minutes < 0) return '';
    if (minutes < 1) return 'less_than_one_min'.tr;
    final int total = minutes.round();
    final int hours = total ~/ 60;
    final int rest = total % 60;
    if (hours == 0) return '$rest ${'duration_min'.tr}';
    if (rest == 0) return '$hours ${'duration_hour'.tr}';
    return '$hours ${'duration_hour'.tr} $rest ${'duration_min'.tr}';
  }

  static String fromSeconds(num? seconds) => seconds == null ? '' : fromMinutes(seconds / 60);

  /// A server duration string, formatted; the original text when it holds no number.
  static String fromText(String? text) {
    final double? minutes = parseMinutes(text);
    return minutes == null ? (text ?? '') : fromMinutes(minutes);
  }
}
