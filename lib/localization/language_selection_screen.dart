import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/localization/widgets/language_tile.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final Map<String,dynamic>? notificationData;
  const LanguageSelectionScreen({super.key, required this.notificationData});

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {

  @override
  void initState() {
    Get.find<LocalizationController>().setInitialIndex();
    _loadDate();
    super.initState();
  }

  void _loadDate()async{
    try {
      await FirebaseMessaging.instance.requestPermission();
    } catch(e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        body: GetBuilder<LocalizationController>(builder: (localizationController){
          return Padding(
            padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 40),

              Text('select_language'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              Text('choose_your_language_to_proceed'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
              const SizedBox(height: Dimensions.paddingSizeExtraLarge),

              Flexible(
                child: ListView.builder(
                    itemCount: localizationController.appLanguages.length,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemBuilder: (context, index) => LanguageTile(
                      language: localizationController.appLanguages[index],
                      isSelected: localizationController.selectIndex == index,
                      onTap: () => localizationController.setSelectIndex(index),
                    )),
              ),
              const SizedBox(height: Dimensions.paddingSizeLarge),

              localizationController.isLoading ?
              Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0)) :
              ButtonWidget(
                  onPressed: (){
                    localizationController.setLanguage(localizationController.appLanguages[localizationController.selectIndex].locale);
                    if(Get.find<AuthController>().isLoggedIn()) {
                      LoginHelper().forLoginUserRoute(widget.notificationData);
                    }else{
                      LoginHelper().forNotLoginUserRoute(widget.notificationData);
                    }
                  },
                  buttonText: 'select'.tr
              )

            ])),
          );
        }),
      ),
    );
  }
}
