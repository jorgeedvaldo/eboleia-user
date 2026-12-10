import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/localization/translation_table.dart';

void main() {
  final TranslationTable english = TranslationTable('en', {'hello': 'Hello', 'only_en': 'Only English'});
  final TranslationTable arabic = TranslationTable('ar', {'hello': 'مرحبا'}, fallback: english);

  test('a key the language has is returned as is', () {
    expect(arabic['hello'], 'مرحبا');
  });

  test('a key the language lacks falls back to English', () {
    expect(arabic.containsKey('only_en'), isTrue);
    expect(arabic['only_en'], 'Only English');
  });

  test('a key nobody has shows a readable label, never the raw key', () {
    expect(arabic['no_trip_found'], 'No trip found');
    expect(english['no_trip_found'], 'No trip found');
    expect(english['Already a sentence'], 'Already a sentence');
    expect(english[''], '');
  });

  test('GetX .tr reads through the table', () {
    Get.addTranslations({'en_US': english, 'ar_SA': arabic});
    Get.locale = const Locale('ar', 'SA');
    expect('hello'.tr, 'مرحبا');
    expect('only_en'.tr, 'Only English');
    expect('missing_key'.tr, 'Missing key');
  });

  test('language entries', () {
    final LanguageModel arabic = LanguageModel(languageName: 'Arabic', countryCode: 'SA', languageCode: 'ar', direction: 'rtl');
    expect(arabic.isRtl, isTrue);
    expect(arabic.translationKey, 'ar_SA');
    expect(LanguageModel(languageName: 'French', languageCode: 'fr').translationKey, 'fr');
  });

  test('picker labels: native name with the English one in brackets', () {
    expect(LanguageModel(languageName: 'English', languageCode: 'en').displayName, 'English');
    expect(LanguageModel(languageName: 'Portuguese', languageCode: 'pt').displayName, 'Português (Portuguese)');
    expect(LanguageModel(languageName: 'Bengali', languageCode: 'bn').displayName, 'বাংলা (Bengali)');
    expect(LanguageModel(languageName: 'Klingon', languageCode: 'tlh').displayName, 'Klingon');
  });
}
