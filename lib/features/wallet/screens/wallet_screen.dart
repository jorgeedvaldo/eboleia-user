import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/profile_type_button_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/features/wallet/screens/loyality_point_screen.dart';
import 'package:ride_sharing_user_app/features/wallet/widget/wallet_money_screen.dart';
import 'package:ride_sharing_user_app/helper/responsive_helper.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}
class _WalletScreenState extends State<WalletScreen> {
  @override
  void initState() {
    super.initState();
    // Reset filters first so the single transaction fetch below uses the default filters.
    Get.find<WalletController>().resetFilters(isUpdate: false);
    Get.find<WalletController>().updateCurrentTabIndex(0);
    Get.find<ProfileController>().getProfileInfo(force: true);
    Get.find<WalletController>().getAddFundPromotionalList();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        Get.find<ProfileController>().getProfileInfo(force: true);
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (res,val){
          if(Get.find<WalletController>().currentTabIndex == 1){
            Get.find<WalletController>().updateCurrentTabIndex(0,isUpdate: true);
          }else{
            if(!res){
              if(Navigator.canPop(context)){
                Get.back();
              }else{
                Get.offAll(()=> const DashboardScreen());
              }
            }
          }
        },
        child: SafeArea(
          top: false,
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: GetBuilder<WalletController>(builder: (walletController) {
              return Stack(children: [
                BodyWidget(
                    appBar: AppBarWidget(
                        title: 'wallet'.tr, centerTitle: true, showBonusHint: true,
                      onBackPressed: (){
                        if(Get.find<WalletController>().currentTabIndex == 1){
                          Get.find<WalletController>().updateCurrentTabIndex(0,isUpdate: true);
                        }else {
                          Get.back();
                        }
                      },
                    ),
                    body:Column(children: [
                      const SizedBox(height: Dimensions.paddingSizeSignUp),

                      Expanded(
                          child: walletController.currentTabIndex == 0 ?
                          const WalletMoneyScreen() :
                          const LoyaltyPointScreen()
                      ),
                    ])
                ),

                Positioned(top: Get.height * (GetPlatform.isIOS ? ResponsiveHelper.isTab ? 0.08 : 0.15 :  0.11), left: Dimensions.paddingSizeSmall,
                  child: SizedBox(height: Get.find<LocalizationController>().isLtr? 45 : 50,
                    width: Get.width-Dimensions.paddingSizeDefault,
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      scrollDirection: Axis.horizontal,
                      itemCount: walletController.walletType.length,
                      itemBuilder: (context, index){
                        return SizedBox(width: Get.width/2.2, child: ProfileTypeButtonWidget(
                          profileTypeName : walletController.walletType[index], index: index,
                        ));

                      },
                    ),
                  ),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}
