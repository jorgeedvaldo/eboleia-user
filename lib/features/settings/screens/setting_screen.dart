import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_asset_image_widget.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/settings/widget/language_select_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/settings/widget/theme_select_bottom_sheet.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/auth/screens/reset_password_screen.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class SettingScreen extends StatefulWidget {
  const SettingScreen({super.key});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {

  @override
  void initState() {
    Get.find<LocalizationController>().setInitialIndex();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final LocalizationController localizationController = Get.find<LocalizationController>();
    final String languageName = localizationController.appLanguages
        .firstWhereOrNull((language) => language.languageCode == localizationController.locale.languageCode)
        ?.displayName ?? '';
    return SafeArea(
      top: false,
      child: Scaffold(body: BodyWidget(
        appBar: AppBarWidget(title: 'settings'.tr, showBackButton: true),
        body: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
          child: Column(children: [
            _SettingRow(
              icon: CustomAssetImageWidget(Images.languageSetting, width: 20, height: 20, color: Theme.of(context).accentTextColor),
              title: 'language'.tr,
              value: languageName,
              onTap: () => showModalBottomSheet(isDismissible: false, enableDrag: false,
                backgroundColor: Theme.of(context).cardColor, context: context, builder: (context) => const LanguageSelectBottomSheet(),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSize),

            GetBuilder<ThemeController>(builder: (themeController) => _SettingRow(
              icon: CustomAssetImageWidget(Images.themeLogo, width: 20, color: Theme.of(context).accentTextColor),
              title: 'theme'.tr,
              value: ThemeSelectBottomSheet.modeName(themeController.themeMode),
              onTap: () => showModalBottomSheet(
                context: context,
                backgroundColor: Theme.of(context).cardColor,
                builder: (_) => const ThemeSelectBottomSheet(),
              ),
            )),
            const SizedBox(height: Dimensions.paddingSize),

            _SettingRow(
              icon: CustomAssetImageWidget(Images.passwordSvg, width: 20, height: 20, color: Theme.of(context).accentTextColor),
              title: Get.find<ProfileController>().profileModel?.data?.loggedInVia != 'otp' ? 'change_password'.tr : 'set_password'.tr,
              onTap: () => Get.to(() =>  const ResetPasswordScreen(fromChangePassword: true, phoneNumber: '')),
            ),

          ]),
        ),
      )),
    );
  }
}

/// One bordered settings card; the whole card is the tap target.
class _SettingRow extends StatelessWidget {
  final Widget icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  const _SettingRow({required this.icon, required this.title, this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(Dimensions.paddingSize);
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: Theme.of(context).primaryColor, width: .5)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: icon,
        title: Text(title, style: textRegular.copyWith(
          fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).textTheme.bodyLarge!.color,
        )),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if(value != null && value!.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
              child: Text(value!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).textTheme.bodyLarge!.color),
              ),
            ),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
          Icon(Icons.arrow_forward_ios_outlined, size: Dimensions.fontSizeLarge, color: Theme.of(context).hintColor),
        ]),
      ),
    );
  }
}
