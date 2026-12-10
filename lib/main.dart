import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/material_bridge_widget.dart';
import 'package:ride_sharing_user_app/features/splash/screens/splash_screen.dart';
import 'package:ride_sharing_user_app/helper/app_state_helper.dart';
import 'package:ride_sharing_user_app/helper/notification_helper.dart';
import 'package:ride_sharing_user_app/helper/di_container.dart' as di;
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/localization/messages.dart';
import 'package:ride_sharing_user_app/theme/dark_theme.dart';
import 'package:ride_sharing_user_app/theme/light_theme.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if(GetPlatform.isAndroid) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCFGqSEiWMItei_AFIUgdM53PWrvyGmjFY",
        appId: "1:76471554747:android:9fb5d198e81cd2b26d0f9e",
        messagingSenderId: "76471554747",
        projectId: "drivevalley-fdb7f",
      ),
    );
  } else if(kIsWeb) {
    // There is no web FirebaseOptions yet: Firebase.initializeApp() throws on web without them,
    // which stopped main() before runApp() and left a blank page. Start the app without Firebase
    // (push notifications / phone OTP via Firebase won't work on web until options are added).
    try {
      await Firebase.initializeApp();
    } catch(e) {
      debugPrint('Firebase not initialized on web: $e');
    }
  } else {
    await Firebase.initializeApp();
  }

  // In release a widget that throws while building is drawn as a plain grey box, which looks
  // like an empty sheet (U-R10). Show a short notice instead; debug keeps the red error screen.
  if(kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) => Builder(builder: (context) => Padding(
      padding: const EdgeInsets.all(12),
      child: Text('something_went_wrong'.tr, textAlign: TextAlign.center,
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
        style: const TextStyle(fontSize: 14, color: Color(0xFF9F9F9F)),
      ),
    ));
  }

  Map<String, Map<String, String>> languages = await di.init();
  AppStateHelper.start();

  RemoteMessage? remoteMessage;
  try {
    remoteMessage = await FirebaseMessaging.instance.getInitialMessage();
    await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
    FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
    // Create the channel up front (same id/sound as NotificationHelper and the manifest's
    // default_notification_channel_id), so pushes shown by the system while the app is in the
    // background or killed use it instead of the fallback "Miscellaneous" channel.
    await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(
      const AndroidNotificationChannel(
        'hexaride', // channel id: keep, the manifest and pushes use it
        'eBoleia',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('notification'),
      ),
    );
  } catch(e) {
    if(kDebugMode) {
      debugPrint('Notification setup failed: $e');
    }
  }
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(MyApp(languages: languages, notificationData: remoteMessage?.data));
}

class MyApp extends StatelessWidget {
  final Map<String, Map<String, String>> languages;
  final Map<String,dynamic>? notificationData;
  const MyApp({super.key, required this.languages, this.notificationData});


  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(builder: (themeController) {
      return GetBuilder<LocalizationController>(builder: (localizeController) {
        return SafeArea(
          top: false,
          child: GetMaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              navigatorKey: Get.key,
              scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {PointerDeviceKind.mouse, PointerDeviceKind.touch},),
              locale: localizeController.locale,
              // Direction comes from the server's language list (or the bundled language's).
              textDirection: localizeController.isLtr ? TextDirection.ltr : TextDirection.rtl,
              supportedLocales: localizeController.supportedLocales,
              // material_ui's delegates: GetMaterialApp only adds the legacy Material ones.
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: SplashScreen(notificationData: notificationData),
              translations: Messages(languages: languages),
              fallbackLocale: AppConstants.languages[0].locale,
              defaultTransition: Transition.fadeIn,
              transitionDuration: const Duration(milliseconds: 500),
              builder:(context,child){
                // Follow the system text size, but keep it within 100%-130% so layouts built for
                // the default size still fit.
                final MediaQueryData mediaQuery = MediaQuery.of(context);
                // GetMaterialApp only accepts a legacy ThemeData, so the material_ui theme is
                // provided here; MaterialBridgeWidget maps it down for GetX and legacy plugins.
                final bool isDark = themeController.themeMode == ThemeMode.system
                    ? mediaQuery.platformBrightness == Brightness.dark
                    : themeController.themeMode == ThemeMode.dark;
                return MediaQuery(
                  data: mediaQuery.copyWith(textScaler: mediaQuery.textScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3)),
                  child: Theme(
                    data: isDark ? darkTheme : lightTheme,
                    child: MaterialBridgeWidget(child: child!),
                  ),
                );
              }
          ),
        );
      });
    });
  }
}
