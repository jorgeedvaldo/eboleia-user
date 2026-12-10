import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/features/wallet/widget/add_fund_dialog.dart';
import 'package:ride_sharing_user_app/features/wallet/widget/point_to_wallet_money_widget.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class WalletMoneyAmountWidget extends StatelessWidget {
  final bool walletMoney;
  const  WalletMoneyAmountWidget({super.key,  this.walletMoney = false});

  @override
  Widget build(BuildContext context) {
    return  GetBuilder<WalletController>(builder: (walletController) {
      return GetBuilder<ProfileController>(
        builder: (profileController) {
          return InkWell(
            onTap: () {
              if(!walletMoney) {
                if(Get.find<ConfigController>().config?.conversionStatus ?? false) {
                  showDialog(barrierDismissible: false,
                    context: context, builder: (_) => const PointToWalletMoneyWidget(),
                  );
                }else {
                  showCustomSnackBar('point_conversion_is_currently_unavailable'.tr);
                }
              }
            },
            child: Padding(padding: const EdgeInsetsDirectional.fromSTEB(
                Dimensions.paddingSizeDefault,0, Dimensions.paddingSizeSmall,Dimensions.paddingSizeSmall),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
                  boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.3), blurRadius: 10, offset: Offset(0, 1))]
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeExtraLarge,
                    vertical: Dimensions.paddingSizeExtraLarge,
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [

                    Row(children: [
                      AppImage(walletMoney ? Images.walletMoney : Images.loyaltyPoint, height: 25, width: 25),

                      if(!walletMoney)...[
                        const SizedBox(width: Dimensions.paddingSizeDefault),
                        Text('${'your_points'.tr}:',style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8)))
                      ],

                      walletMoney ?
                      const SizedBox(width: Dimensions.paddingSizeDefault) : const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                      Text(
                        walletMoney ? PriceConverter.convertPrice(profileController.profileModel?.data?.wallet?.walletBalance ?? 0)
                            : (profileController.profileModel?.data?.loyaltyPoints ?? '0').toString(),
                        style: textRobotoBold.copyWith(fontSize: Dimensions.fontSizeExtraLarge, color: Theme.of(context).accentTextColor),
                      ),
                      const SizedBox(width: Dimensions.paddingSizeDefault),
                    ]),

                    walletMoney ? (Get.find<ConfigController>().config?.walletAddFundStatus ?? false) ?
                    IconTapTarget(semanticLabel: 'add_fund'.tr,
                      onTap: ()=> Get.materialDialog(AddFundDialog(), barrierDismissible: false),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(50)
                        ),
                        child: Icon(Icons.add, color: AppColors.secondary),
                      ),
                    ) : const SizedBox() :
                    Icon(
                      Icons.arrow_forward_ios,size: Dimensions.iconSizeMedium,
                      color: Theme.of(context).accentTextColor,
                    ),

                  ]),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}
