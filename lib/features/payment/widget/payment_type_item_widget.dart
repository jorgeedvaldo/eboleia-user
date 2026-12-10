import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/payment/controllers/payment_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class PaymentTypeItem extends StatelessWidget {
  final String title;
  final int index;
  final int selectedIndex;

  const PaymentTypeItem({super.key, required this.title, required this.index, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PaymentController>(builder: (paymentController) {
          return InkWell(
            onTap: () => paymentController.setPaymentType(index),
            child:(Get.find<PaymentController>().paymentGateways?.isEmpty ?? false) && title == 'digital' ?
            const SizedBox() :
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              child: Row(children: [
                Container(width: 16,height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeThree - 1),
                    color: index == selectedIndex ? Theme.of(context).primaryColor: null,
                    border: Border.all(
                      width: 1.5,
                      color: index == selectedIndex ? Theme.of(context).primaryColor :
                      Theme.of(context).hintColor,
                    ),
                  ),
                    child:  Center(child: Icon(
                        Icons.check, size: 11,
                        color: index == selectedIndex ? AppColors.secondary : Colors.transparent ,
                    )),
                ),
                const SizedBox(width: Dimensions.paddingSizeDefault),

                Text(title.tr,
                    style: index == selectedIndex ?
                    textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color) :
                    textRegular.copyWith(color: Theme.of(context).hintColor)),

                if(title == 'wallet' && index == selectedIndex)
                  Expanded(child: GetBuilder<ProfileController>(builder: (profileController) {
                    return Text.rich(
                      textAlign: TextAlign.right,
                      TextSpan(children: [
                        TextSpan(text: '${'available'.tr}: ',
                          style: textRegular.copyWith(color: Theme.of(context).hintColor),
                        ),
                        TextSpan(text: PriceConverter.convertPrice(
                          profileController.profileModel?.data?.wallet?.walletBalance ?? 0,
                        ),
                          style: textRobotoMedium.copyWith(color: Theme.of(context).hintColor),
                        ),
                      ]),
                    );
                  })),
              ]),
            ),
          );
        });
  }
}