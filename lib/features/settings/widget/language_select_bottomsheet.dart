import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/localization/widgets/language_tile.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class LanguageSelectBottomSheet extends StatelessWidget {
  const LanguageSelectBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
      return GetBuilder<LocalizationController>(builder: (localizationController){
        return PopScope(onPopInvokedWithResult: (didPop, val){
          localizationController.setInitialIndex();
        },
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Container(width: double.infinity,padding: const EdgeInsets.all(Dimensions.paddingSizeExtraLarge),
                child: Column(children: [
                  AppImage(Images.smallIcon,height: 10,width: 40,),
            
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall,),
                  Text('select_language'.tr,style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),),
            
                  const SizedBox(height: Dimensions.paddingSizeSmall,),
                  Text('choose_your_language_to_processed'.tr,style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),),
            
                  const SizedBox(height: Dimensions.paddingSizeLarge),
                  ListView.builder(
                    itemCount: localizationController.appLanguages.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) => LanguageTile(
                      language: localizationController.appLanguages[index],
                      isSelected: localizationController.selectIndex == index,
                      onTap: () => localizationController.setSelectIndex(index),
                    )),

                 const SizedBox(height: Dimensions.paddingSizeDefault,),
                  ButtonWidget(buttonText: 'update'.tr,backgroundColor: Theme.of(context).primaryColor, onPressed: (){
                    localizationController.setLanguage(localizationController.appLanguages[localizationController.selectIndex].locale);
                    Get.back();
                  },)
                ]),
              ),
            ),
          ),
        );
      });
  }
}
