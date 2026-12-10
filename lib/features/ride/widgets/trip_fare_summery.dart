import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/payment/widget/payment_item_info_widget.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/coupon/controllers/coupon_controller.dart';
import 'package:ride_sharing_user_app/features/payment/controllers/payment_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class TripFareSummery extends StatelessWidget {
  final bool fromPayment;
  final bool fromParcel;
  final double? tripFare;
  final double? discountFare;
  final double? discountAmount;
  final double? regularRideFare;
  const TripFareSummery({super.key, this.fromPayment = false,  this.tripFare, required this.fromParcel,this.discountFare,this.discountAmount, this.regularRideFare});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController) {
      return GetBuilder<CouponController>(builder: (couponController) {
        return GetBuilder<PaymentController>(builder: (paymentController) {
          double total = 0;
          if (fromPayment) {
            total = (rideController.finalFare?.paidFare ?? 0) + double.parse(paymentController.tipAmount);
          } else {
            total = rideController.tripDetails?.paidFare ?? 0;
          }
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
              color: fromPayment ? null : Theme.of(context).hintColor.withValues(alpha:0.06),
            ),
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Column(children: [
              if(!fromPayment)...[
                if(rideController.rideType == RideType.shared)...[
                  _FarePriceRow(priceTitle: 'regular_fare', tripFare: regularRideFare, discountFare: 0, discountAmount: 0, makePriceBold: false),
                  const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                  _FarePriceRow(priceTitle: 'shared_fare', tripFare: tripFare, discountFare: 0, discountAmount: 0)
                ]
                else
                  _FarePriceRow(priceTitle: 'fare_price', tripFare: tripFare, discountFare: discountFare, discountAmount: discountAmount)
              ],

              if(fromPayment)
                PaymentItemInfoWidget(
                  icon: Images.farePrice,
                  title: 'fare_fee'.tr,
                  amount: rideController.finalFare?.distanceWiseFare ?? 0,
                ),

              if(fromPayment && !fromParcel && (rideController.finalFare?.cancellationFee ?? 0.toDouble()) > 0)
                PaymentItemInfoWidget(
                  icon: Images.idleHourIcon,
                  title: 'cancellation_price'.tr,
                  amount: rideController.finalFare?.cancellationFee ?? 0,
                ),

              if(fromPayment && !fromParcel && (rideController.finalFare?.idleFee ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(
                  icon: Images.idleHourIcon,
                  title: 'idle_price'.tr,
                  amount: rideController.finalFare?.idleFee ?? 0,
                ),

              if(fromPayment && !fromParcel && (rideController.finalFare?.delayFee ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(
                  icon: Images.waitingPrice,
                  title: 'delay_price'.tr,
                  amount: rideController.finalFare?.delayFee ?? 0,
                ),

              if(fromPayment && (rideController.finalFare?.couponAmount ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(
                  icon: Images.profileMyWallet,
                  title: 'coupon_discount'.tr,
                  amount: rideController.finalFare?.couponAmount ?? 0,
                  discount: true,
                ),

              if(fromPayment && ((rideController.finalFare?.discountAmount ?? 0).toDouble() > 0))
                PaymentItemInfoWidget(
                  icon: Images.discount,
                  title: 'discount'.tr,
                  amount: rideController.finalFare?.discountAmount ?? 0,
                  discount: true,
                ),

              if(fromPayment && (rideController.finalFare?.vatTax ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(
                  icon: Images.farePrice,
                  title: 'vat_tax'.tr,
                  amount: rideController.finalFare?.vatTax ?? 0,
                ),

              if(fromPayment && double.parse(paymentController.tipAmount) > 0)
                PaymentItemInfoWidget(
                  icon: Images.farePrice, title: 'tips'.tr,
                  amount: double.parse(paymentController.tipAmount),
                  toolTipText: 'tips_tooltip',
                ),

              if(fromPayment)
                PaymentItemInfoWidget(title: 'sub_total'.tr, amount: total, isSubTotal: true),

              if(!fromPayment)
                const SizedBox(height: Dimensions.paddingSizeSmall),

              if(fromPayment)
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),

              if(!fromPayment)
                GetBuilder<ParcelController>(builder: (parcelController) {
                  return !parcelController.payReceiver ?
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Row(children: [
                      AppImage(Images.paymentTypeIcon, height: 15, width: 15, color: Theme.of(context).textTheme.bodyMedium?.color),
                      const SizedBox(width: Dimensions.paddingSizeSmall),

                      Text('payment'.tr, style: textRegular.copyWith(
                        color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: Dimensions.fontSizeDefault,
                      )),
                    ])),
                    Container(
                      padding: const EdgeInsetsDirectional.only(start: Dimensions.paddingSizeSmall),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(
                        Dimensions.paddingSizeExtraSmall,
                      )),
                      child: DropdownButton<String>(
                        value: paymentController.paymentTypeIndex == 0 ?
                        'cash' :
                        paymentController.paymentTypeIndex == 1 ?
                        'digital' :
                        'wallet',
                        items: paymentController.paymentTypeList.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value.tr,
                              style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault,color: Theme.of(context).accentTextColor),
                              textAlign: TextAlign.right,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if(value == 'wallet' &&
                              (discountAmount != null && (discountAmount ?? 0).toDouble() > 0 ? discountFare ?? 0 : tripFare ?? 0) > (Get.find<ProfileController>().profileModel?.data?.wallet?.walletBalance ?? 0)
                          ){
                            showCustomSnackBar(
                               'your_wallet_has_insufficient_balance'.tr,
                              isError: true,
                              subMessage: '${'wallet_balance'.tr}: ${PriceConverter.convertPrice(Get.find<ProfileController>().profileModel?.data?.wallet?.walletBalance ?? 0)}'
                            );
                          }else{
                             paymentController.setPaymentType(value == 'cash' ? 0 : value == 'digital' ? 1 : 2);
                          }
                        },
                        isExpanded: false,
                        alignment: AlignmentDirectional.centerEnd,
                        underline: const SizedBox(),
                        iconEnabledColor: Theme.of(context).primaryColor,
                        icon: const Padding(
                          padding: EdgeInsetsDirectional.only(start: 4),
                          child: Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                      ),
                    )
                  ]) :
                  const SizedBox();
                })

            ]),
          );
        });
      });
    });
  }
}

class _FarePriceRow extends StatelessWidget {
  final double? tripFare;
  final double? discountFare;
  final double? discountAmount;
  final String priceTitle;
  final bool makePriceBold;
  const _FarePriceRow({this.tripFare, this.discountFare, this.discountAmount, required this.priceTitle, this.makePriceBold = true});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Row(children: [
        AppImage(Images.farePrice, height: 15, width: 15, color: Theme.of(context).textTheme.bodyMedium?.color),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Flexible(child: Text(priceTitle.tr, style: textRegular.copyWith(
          color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: Dimensions.fontSizeDefault,
        ))),
      ])),

      Row(children: [
        if(discountAmount != null && (discountAmount ?? 0).toDouble() > 0)
          Text(PriceConverter.convertPrice(tripFare!),
            style: makePriceBold ?
            textRobotoBold.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).hintColor,
              decoration: TextDecoration.lineThrough,
              decorationColor: Theme.of(context).hintColor,
            ) :
            textRobotoRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).hintColor,
              decoration: TextDecoration.lineThrough,
              decorationColor: Theme.of(context).hintColor,
            ),
          ),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),

        Container(
          decoration: BoxDecoration(
              color: makePriceBold ? Theme.of(context).primaryColor.withValues(alpha: 0.5) : null,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall)
          ),
          padding: EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
          child: Text(' ${PriceConverter.convertPrice(discountAmount != null && (discountAmount ?? 0).toDouble() > 0 ? discountFare ?? 0 : tripFare ?? 0)}',
            style: makePriceBold ?
            textRobotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium?.color) :
            textRobotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)) ,
          ),
        ),
      ])
    ]);
  }
}
