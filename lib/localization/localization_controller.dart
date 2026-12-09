import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/localization/language_model.dart';
import 'package:ride_sharing_user_app/localization/translation_table.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app language: the languages in [AppConstants.languages], their strings from the json
/// bundled in assets/language, the text direction, and switching.
class LocalizationController extends GetxController implements GetxService {
  final SharedPreferences sharedPreferences;

  LocalizationController({required this.sharedPreferences}) {
    loadCurrentLanguage();
  }

  Locale _locale = AppConstants.languages[0].locale;
  bool _isLtr = true;
  int _selectIndex = 0;
  List<LanguageModel> _languages = [];

  Locale get locale => _locale;
  bool get isLtr => _isLtr;
  int get selectIndex => _selectIndex;
  /// Search results for the language list.
  List<LanguageModel> get languages => _languages;
  /// The languages the rider can pick.
  List<LanguageModel> get appLanguages => AppConstants.languages;
  bool isLoading = false;

  /// Locales Flutter's own widgets (date pickers, text selection, ...) are told about. A language
  /// Flutter has no built-in strings for still gets our strings, but its Material texts fall
  /// back to English instead of failing.
  List<Locale> get supportedLocales {
    final List<Locale> locales = [];
    for (final LanguageModel language in AppConstants.languages) {
      if (GlobalMaterialLocalizations.delegate.isSupported(language.locale)) {
        locales.add(language.locale);
      }
    }
    if (!locales.any((locale) => locale.languageCode == 'en')) {
      locales.add(const Locale('en', 'US'));
    }
    return locales;
  }

  /// Reads the bundled json of every language in [AppConstants.languages] and returns the
  /// tables to hand to GetX at start-up. A language without its own json uses English.
  static Future<Map<String, Map<String, String>>> loadTranslations() async {
    final Map<String, Map<String, String>> bundled = {};
    for (final LanguageModel language in AppConstants.languages) {
      final Map<String, String>? strings = await _loadBundled(language.languageCode);
      if (strings != null) {
        bundled[language.languageCode] = strings;
      }
    }

    final TranslationTable english = TranslationTable('en', bundled['en'] ?? const <String, String>{});
    final Map<String, Map<String, String>> translations = {};
    for (final LanguageModel language in AppConstants.languages) {
      translations[language.translationKey] = language.languageCode == 'en' ? english
          : TranslationTable(language.languageCode, bundled[language.languageCode] ?? bundled['en'] ?? const <String, String>{}, fallback: english);
    }
    return translations;
  }

  /// assets/language/<code>.json, or null when the app ships no file for [code].
  static Future<Map<String, String>?> _loadBundled(String code) async {
    try {
      final String raw = await rootBundle.loadString('assets/language/$code.json');
      final Map<String, dynamic> decoded = jsonDecode(raw);
      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (_) {
      return null;
    }
  }

  LanguageModel _languageFor(Locale locale) {
    return AppConstants.languages.firstWhereOrNull((language) => language.languageCode == locale.languageCode)
        ?? AppConstants.languages[0];
  }

  void _applyLocale(LanguageModel language) {
    _locale = language.locale;
    _isLtr = !language.isRtl;
  }

  void setLanguage(Locale locale) {
    _applyLocale(_languageFor(locale));
    Get.updateLocale(_locale);
    saveLanguage(_locale);
    isLoading = true;
    update();

    Address? address;
    try {
      address = Address.fromJson(jsonDecode(sharedPreferences.getString(AppConstants.userAddress)!));
      // ignore: empty_catches
    }catch(e) {
    }
    Get.find<ApiClient>().updateHeader(sharedPreferences.getString(AppConstants.token) ?? '', address);
    backendLanguageUpdate();
  }

  void loadCurrentLanguage() async {
    if(sharedPreferences.containsKey(AppConstants.languageCode)){
      // A saved language no longer in AppConstants.languages falls back to the first one.
      _applyLocale(_languageFor(Locale(sharedPreferences.getString(AppConstants.languageCode)!)));
      update();
    }
  }

  void saveLanguage(Locale locale) async {
    sharedPreferences.setString(AppConstants.languageCode, locale.languageCode);
    sharedPreferences.setString(AppConstants.countryCode, locale.countryCode ?? '');
    update();
  }

  void setSelectIndex(int index) {
    _selectIndex = index;
    update();
  }

  void searchLanguage(String query, BuildContext context) {
    if (query.isEmpty) {
      _languages = List.of(appLanguages);
      update();
    } else {
      _selectIndex = -1;
      _languages = appLanguages.where((language) => language.languageName.toLowerCase().contains(query.toLowerCase())).toList();
      update();
    }
  }

  void initializeAllLanguages(BuildContext context) {
    if (_languages.isEmpty) {
      _languages = List.of(appLanguages);
    }
  }

  /// Highlights the language in use, or the default one before the rider has picked one.
  void setInitialIndex(){
    int index = appLanguages.indexWhere((language) => language.languageCode == locale.languageCode);
    if(!haveLocalLanguageCode()) {
      final int defaultIndex = appLanguages.indexWhere((language) => language.isDefault);
      if(defaultIndex != -1) index = defaultIndex;
    }
    _selectIndex = index == -1 ? 0 : index;
  }

  Future<void> backendLanguageUpdate() async {
    await Get.find<ApiClient>().postData(AppConstants.changeLanguage, {});
    isLoading = false;
    update();
  }

  bool haveLocalLanguageCode() {
    if(sharedPreferences.containsKey(AppConstants.languageCode)) {
      return true;
    }else{
      return false;
    }
  }

}
