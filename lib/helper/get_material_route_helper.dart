import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';

/// Drop-in replacements for [Get.bottomSheet] and [Get.dialog].
///
/// GetX builds its bottom sheets and dialogs on legacy `package:flutter/material.dart`, so the
/// only material_ui Material above their content is the root one from MaterialBridgeWidget,
/// which sits under the route. InkWell ripples inside the sheet would be painted there,
/// hidden behind the sheet. Wrapping the content in its own transparent Material keeps the
/// ripples visible; a transparent Material does not absorb taps, so barrier dismissal still
/// works.
///
/// Same parameters as GetX; switch back to Get.bottomSheet/Get.dialog once GetX uses material_ui.
extension GetMaterialRouteHelper on GetInterface {
  Future<T?> materialBottomSheet<T>(
    Widget bottomsheet, {
    Color? backgroundColor,
    double? elevation,
    bool persistent = true,
    ShapeBorder? shape,
    Clip? clipBehavior,
    Color? barrierColor,
    bool? ignoreSafeArea,
    bool isScrollControlled = false,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    RouteSettings? settings,
    Duration? enterBottomSheetDuration,
    Duration? exitBottomSheetDuration,
  }) {
    return bottomSheet<T>(
      Material(type: MaterialType.transparency, child: bottomsheet),
      backgroundColor: backgroundColor,
      elevation: elevation,
      persistent: persistent,
      shape: shape,
      clipBehavior: clipBehavior,
      barrierColor: barrierColor,
      ignoreSafeArea: ignoreSafeArea,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      settings: settings,
      enterBottomSheetDuration: enterBottomSheetDuration,
      exitBottomSheetDuration: exitBottomSheetDuration,
    );
  }

  Future<T?> materialDialog<T>(
    Widget widget, {
    bool barrierDismissible = true,
    Color? barrierColor,
    bool useSafeArea = true,
    GlobalKey<NavigatorState>? navigatorKey,
    Object? arguments,
    Duration? transitionDuration,
    Curve? transitionCurve,
    String? name,
    RouteSettings? routeSettings,
  }) {
    return dialog<T>(
      Material(type: MaterialType.transparency, child: widget),
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      useSafeArea: useSafeArea,
      navigatorKey: navigatorKey,
      arguments: arguments,
      transitionDuration: transitionDuration,
      transitionCurve: transitionCurve,
      name: name,
      routeSettings: routeSettings,
    );
  }
}
