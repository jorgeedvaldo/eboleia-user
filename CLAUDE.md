# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

HexaRide User App (package name `ride_sharing_user_app`, product name "Drivemond") is the rider-facing Flutter app for a ride-sharing/parcel-delivery platform by 6amTech. It talks to a Laravel-style REST backend plus a Pusher websocket server for realtime trip events and live driver location.

- Android application ID / iOS bundle ID: `com.sixamtech.hexarideuser`
- Flutter SDK constraint: `>=3.3.4 <4.0.0` (developed against Flutter 3.47.3)
- State management / DI / navigation: GetX (`package:get`)

## Common commands

```bash
flutter pub get                      # install dependencies
flutter analyze                      # static analysis (uses analysis_options.yaml / flutter_lints)
flutter test                         # run all tests
flutter test test/widget_test.dart   # run a single test file
flutter run                          # run on a connected device/emulator
flutter build apk --release          # Android release build
flutter build ios --release          # iOS release build
```

There is only one test file (`test/widget_test.dart`, a default counter smoke test) — the project has no real automated test suite, so don't assume behavior is covered by tests.

### Switching backend environment (`get_demo_app.sh`)

`baseUrl` in [lib/util/app_constants.dart](lib/util/app_constants.dart) is a single hardcoded string, not a Flutter flavor/dart-define. `get_demo_app.sh` (run with `bash get_demo_app.sh`) is an interactive script used by the 6amTech team to rewrite `baseUrl`, deep-link domains, and Google Maps/Sign-In client IDs across `app_constants.dart`, `web/index.html`, the Android manifest, and iOS `AppDelegate.swift`/`Info.plist` for a chosen environment (demo/dev/install/test/update/codecanyon). Don't hand-edit `baseUrl` and expect it to be the "right" way to switch environments if this script exists — prefer it, or ask before diverging from it.

## Architecture

### Layered, per-feature structure

All app code lives under `lib/features/<feature>/`, and every feature follows the same four-layer split:

```
features/<feature>/
  controllers/             GetxController — UI state + orchestration, calls into services
  domain/
    models/                Plain Dart model classes (fromJson/toJson)
    repositories/
      <name>_repository_interface.dart   abstract contract
      <name>_repository.dart             implementation — the ONLY layer that calls ApiClient
    services/
      <name>_service_interface.dart      abstract contract
      <name>_service.dart                implementation — thin pass-through to the repository
  screens/                  full-page widgets
  widgets/                  feature-local reusable widgets
```

Data flow is strictly one-directional: `Controller -> ServiceInterface -> Service -> RepositoryInterface -> Repository -> ApiClient -> backend`. Services in this codebase are largely pass-through wrappers around the repository (business logic mostly lives in controllers, not services) — keep new features consistent with that even though it looks like boilerplate.

All repositories implement the shared generic contract in [lib/interface/repository_interface.dart](lib/interface/repository_interface.dart) (`add`/`update`/`delete`/`getList`/`get`); most features only use a handful of these and throw `UnimplementedError()` for the rest, so don't be surprised by stub methods in a repository.

### Dependency injection

Everything is wired by hand in [lib/helper/di_container.dart](lib/helper/di_container.dart) using `Get.lazyPut`, called once from `main()`. When adding a new feature, register its Repository, RepositoryInterface, Service, ServiceInterface, and Controller here in the existing Core → Service → Repository → Controller ordering. `ApiClient` and `SharedPreferences` are the two foundational singletons everything else depends on (`Get.find()`).

### Networking

[lib/data/api_client.dart](lib/data/api_client.dart) is the single HTTP client (`GetxService`, built on `package:http`) used by every repository — `getData`/`postData`/`putData`/`deleteData`/`postMultipartData(Conversation)`. It injects auth/localization/zone headers on every request, has a 30s timeout, and normalizes both transport failures and non-200 API responses into a `get.dart` `Response` (never throws). API endpoint paths are centralized as string constants in [lib/util/app_constants.dart](lib/util/app_constants.dart) rather than being inlined in repositories.

[lib/data/api_checker.dart](lib/data/api_checker.dart)'s `ApiChecker.checkApi(response)` is the standard way UI code reacts to a failed response: 401 clears session and forces re-login, 403/422 show the first backend validation error via a snackbar, others show `statusText`. Call this after any repository/service call whose result you display to the user, following the existing controller patterns.

### Realtime updates (Pusher)

[lib/helper/pusher_helper.dart](lib/helper/pusher_helper.dart) manages a `dart_pusher_channels` websocket connection (config pulled from `ConfigController`) and subscribes to private per-trip channels (`private-driver-trip-accepted.<tripId>`, `-started`, `-cancelled`, `-completed`, `private-driver-payment-received.<tripId>`) to drive ride-state transitions and screen navigation as the driver's trip status changes. Continuous live driver location tracking is a separate concern under `features/realtime_location_trac/`. When touching trip lifecycle logic, check `pusher_helper.dart` for side effects — a lot of navigation and state mutation across `RideController`, `ParcelController`, `MapController`, and `SafetyAlertController` is centralized there rather than in the screens themselves.

### Navigation

There is no named-route table — `RouteHelper` ([lib/helper/route_helper.dart](lib/helper/route_helper.dart)) is mostly commented-out scaffolding. Navigation is done directly with GetX: `Get.to(() => SomeScreen(...))`, `Get.off(...)`, `Get.offAll(...)`, passing constructor arguments straight to the widget.

### State management pattern

Controllers extend `GetxController` (some also `implements GetxService` to survive route changes) and call `update()` to trigger `GetBuilder` rebuilds — this app does not use `Obx`/`.obs` reactive state or `Rx` types. Screens read controller state via `Get.find<XController>()` inside `GetBuilder<XController>(builder: (controller) => ...)`.

### Localization

Two supported locales are declared in `AppConstants.languages` (`en`/`US`, `ar`/`SA`) backed by JSON files in `assets/language/`. `di_container.dart` loads these into memory at startup and passes them into GetX's `Messages`/`GetMaterialApp(translations:...)`; strings are read with the `'key'.tr` extension. `LocalizationController` persists the chosen locale to `SharedPreferences`.

### Theming

`ThemeController` toggles between `lightTheme`/`darkTheme` (in `lib/theme/`) and persists the choice via `SharedPreferences`; `AppConstants.fontFamily` (`SFProText`) plus `Roboto` are the two font families bundled in `pubspec.yaml`.

### Firebase

Firebase (`firebase_core`, `firebase_auth`, `firebase_messaging`) is initialized in `main()` — Android uses inline `FirebaseOptions` (hardcoded API key/appId), other platforms use the platform config files under `android/`/`ios/`. Push notification handling lives in [lib/helper/notification_helper.dart](lib/helper/notification_helper.dart) and [lib/helper/firebase_helper.dart](lib/helper/firebase_helper.dart).
