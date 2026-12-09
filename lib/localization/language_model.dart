import 'package:flutter/widgets.dart';
import 'package:ride_sharing_user_app/localization/language_names.dart';

class LanguageModel {
  /// Flag shown in the language picker.
  String? imageUrl;
  String languageName;
  String languageCode;
  String? countryCode;
  /// 'ltr' or 'rtl'.
  String direction;
  bool isDefault;

  LanguageModel({
    this.imageUrl, required this.languageName, this.countryCode, required this.languageCode,
    this.direction = 'ltr', this.isDefault = false,
  });

  bool get isRtl => direction == 'rtl';

  /// The picker label: the native name with the English name in brackets ('বাংলা (Bengali)'),
  /// or just the name when the two are the same ('English') or the native name is unknown.
  String get displayName {
    final String? native = nativeLanguageNames[languageCode];
    if (native == null || native.toLowerCase() == languageName.toLowerCase()) return languageName;
    return '$native ($languageName)';
  }

  Locale get locale => Locale(languageCode, countryCode);

  /// The key GetX stores this language's strings under ('en_US', or just 'fr' without a country).
  String get translationKey => countryCode == null || countryCode!.isEmpty ? languageCode : '${languageCode}_$countryCode';
}
