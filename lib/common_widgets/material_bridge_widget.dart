// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

/// Lets `package:material_ui` widgets and legacy `package:flutter/material.dart` widgets
/// (GetX's routes, bottom sheets and snackbars, and plugins such as country_code_picker)
/// live in one tree while GetMaterialApp is still built on the legacy MaterialApp.
///
/// Place it once, in GetMaterialApp's builder, under a material_ui [Theme]:
/// - [MaterialUiCompatibilityBridge] copies that [Theme] down to a legacy Theme and adds the
///   legacy localizations, so legacy widgets and `Get.isDarkMode` follow the app theme.
/// - A material_ui [ScaffoldMessenger] above the Navigator, so
///   `ScaffoldMessenger.of(Get.context!)` finds one.
/// - A transparent Material of each kind, so InkWell/TextField inside a GetX bottom sheet or
///   dialog (which only provides a legacy Material) still find a Material ancestor.
///
/// Remove this once GetX and the other plugins have moved to material_ui.
class MaterialBridgeWidget extends StatelessWidget {
  final Widget child;
  const MaterialBridgeWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(
      child: ScaffoldMessenger(
        child: legacy.Material(
          type: legacy.MaterialType.transparency,
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ),
    );
  }
}
