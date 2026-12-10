import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
/// Lets the rider pick light, dark, or follow the phone's setting.
class ThemeSelectBottomSheet extends StatelessWidget {
  const ThemeSelectBottomSheet({super.key});

  static String modeName(ThemeMode mode) => switch(mode) {
    ThemeMode.system => 'system_default'.tr,
    ThemeMode.light => 'light'.tr,
    ThemeMode.dark => 'dark'.tr,
  };

  static IconData _modeIcon(ThemeMode mode) => switch(mode) {
    ThemeMode.system => Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GetBuilder<ThemeController>(builder: (themeController) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('theme'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            for(final ThemeMode mode in const [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
              ListTile(
                selected: themeController.themeMode == mode,
                selectedColor: Theme.of(context).primaryColor,
                leading: Icon(_modeIcon(mode)),
                title: Text(modeName(mode), style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault)),
                trailing: themeController.themeMode == mode ? Icon(Icons.check_circle, color: Theme.of(context).accentTextColor) : null,
                onTap: () {
                  themeController.setThemeMode(mode);
                  Navigator.of(context).pop();
                },
              ),
          ]),
        );
      }),
    );
  }
}
