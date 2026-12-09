import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends GetxController with WidgetsBindingObserver {
  final SharedPreferences sharedPreferences;
  ThemeController({required this.sharedPreferences}) {
    _loadCurrentTheme();
  }

  ThemeMode _themeMode = ThemeMode.light;

  /// Light, dark, or follow the phone (system default).
  ThemeMode get themeMode => _themeMode;

  /// Whether the dark theme is on screen right now, resolving [ThemeMode.system] against the
  /// phone's current brightness.
  bool get darkTheme => _themeMode == ThemeMode.system
      ? WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark
      : _themeMode == ThemeMode.dark;

   String _lightMap = '[]';
   String _darkMap = '[]';

  String get lightMap => _lightMap;
  String get darkMap => _darkMap;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  /// The phone switched between light and dark; screens that follow the system re-read [darkTheme].
  @override
  void didChangePlatformBrightness() {
    if(_themeMode == ThemeMode.system) {
      update();
    }
  }

  /// Kept for callers that only know light/dark.
  void changeThemeSetting(bool theme) => setThemeMode(theme ? ThemeMode.dark : ThemeMode.light);

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    sharedPreferences.setString(AppConstants.themeMode, mode.name);
    // The old flag stays in sync for code (and older app versions) that still read it.
    sharedPreferences.setBool(AppConstants.theme, mode == ThemeMode.dark);
    update();
  }

  void _loadCurrentTheme() async {
    final String? savedMode = sharedPreferences.getString(AppConstants.themeMode);
    _themeMode = ThemeMode.values.firstWhereOrNull((mode) => mode.name == savedMode)
        ?? ((sharedPreferences.getBool(AppConstants.theme) ?? false) ? ThemeMode.dark : ThemeMode.light);
    update();
    _lightMap = await rootBundle.loadString('assets/map/light_map.json');
    _darkMap = await rootBundle.loadString('assets/map/dark_map.json');
    update();
  }
}
