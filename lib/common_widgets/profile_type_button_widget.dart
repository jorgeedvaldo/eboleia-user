import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';


import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class ProfileTypeButtonWidget extends StatelessWidget {
  final int index;
  final String profileTypeName;
  const ProfileTypeButtonWidget({super.key, required this.index, required this.profileTypeName});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<WalletController>(builder: (walletController) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
        child: InkWell(
          onTap: ()=> walletController.currentTabIndex == index ? null :
              walletController.updateCurrentTabIndex(index, isUpdate: true),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            decoration: BoxDecoration(
              border: Border.all(
                width: .5,
                color: index == walletController.currentTabIndex ?
                Theme.of(context).colorScheme.onSecondary: Theme.of(context).hintColor,
              ),
              color: index == walletController.currentTabIndex ?
              Theme.of(context).primaryColor : Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment : CrossAxisAlignment.center,children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                  profileTypeName.tr,
                  textAlign: TextAlign.center, maxLines: 1, softWrap: false,
                  style: textSemiBold.copyWith(
                      color : index == walletController.currentTabIndex ?
                      AppColors.secondary :
                      Theme.of(context).hintColor.withValues(alpha:.65), fontSize: Dimensions.fontSizeLarge),
                )),
              ),
            ],
            ),
          ),
        ),
      );
    });
  }
}