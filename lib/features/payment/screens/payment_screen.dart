import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/payment/screens/digital_payment_screen.dart';
import 'package:ride_sharing_user_app/features/payment/widget/apply_coupon.dart';
import 'package:ride_sharing_user_app/features/payment/widget/digital_card_payment_widget.dart';
import 'package:ride_sharing_user_app/features/payment/widget/payment_type_item_widget.dart';
import 'package:ride_sharing_user_app/features/payment/widget/tips_widget.dart';
import 'package:ride_sharing_user_app/features/ride/widgets/trip_fare_summery.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/coupon/controllers/coupon_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/payment/controllers/payment_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class PaymentScreen extends StatefulWidget {
  final bool fromParcel;
  const PaymentScreen({super.key,  this.fromParcel = false});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> with WidgetsBindingObserver{
  bool collapsed = false;
  bool _isDigitalPaymentOpen = false;
  TextEditingController tipsAmountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if(Get.find<ProfileController>().profileModel?.data?.wallet == null){
      Get.find<ProfileController>().getProfileInfo();
    }
    Get.find<PaymentController>().initPayment();
    Get.find<PaymentController>().getPaymentGetWayList();
    Get.find<PaymentController>().setPaymentByName(Get.find<RideController>().tripDetails?.paymentMethod??'cash');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if(state != AppLifecycleState.resumed || !mounted) return;
    // Only the visible screen re-syncs; a PaymentScreen under another route leaves it to that route.
    if(!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final String? tripId = Get.find<RideController>().tripDetails?.id;
    if(tripId == null) return;

    Get.find<RideController>().getRideDetails(tripId).then((value) {
      if(value.statusCode != 200) return;
      if(Get.find<RideController>().tripDetails?.paymentStatus == 'paid'){
        Get.offAll(()=> const DashboardScreen());
      }else{
        // The gateway list is static for the session, so it isn't refetched here.
        Get.find<RideController>().getFinalFare(tripId);
        Get.find<PaymentController>().initPayment();
        Get.find<PaymentController>().setPaymentByName(Get.find<RideController>().tripDetails?.paymentMethod??'cash');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      top: false,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, val) async {
          Get.find<BottomMenuController>().navigateToDashboard();
          return;
        },
        child: Scaffold(
          body: GetBuilder<PaymentController>(builder: (paymentController) {
            tipsAmountController.text = '${'tips'.tr}-${'\$${paymentController.tipAmount}'}';
              return BodyWidget(
                appBar: AppBarWidget(
                  title: 'payment'.tr,
                  onBackPressed: () => Get.find<BottomMenuController>().navigateToDashboard(),
                ),
                body: GetBuilder<CouponController>(builder: (couponController) {
                  return SingleChildScrollView(child: Column(children: [

                    GetBuilder<RideController>(builder: (rideController){

                      String firstRoute = '';
                      String secondRoute = '';
                      final List<String> extraRoute = rideController.tripDetails?.intermediateAddressList ?? [];
                      if(extraRoute.isNotEmpty) {
                        firstRoute = extraRoute[0];
                      }
                      if(extraRoute.length > 1) {
                        secondRoute = extraRoute[1];
                      }

                      return Padding(
                        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                        child: Column(children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
                            Flexible(child: Text('payment'.tr,
                              style: textBold.copyWith(
                                fontSize: Dimensions.fontSizeLarge,
                                color: Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                            )),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal : Dimensions.paddingSizeSmall,
                                vertical: Dimensions.paddingSizeThree,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).hintColor.withValues(alpha:.08),
                                borderRadius: BorderRadius.circular(Dimensions.radiusExtraLarge),
                              ),
                              child: Row(children: [
                                Text(paymentController.paymentType.tr,
                                  style: textMedium.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color),
                                ),

                                const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                                SizedBox(width: Dimensions.iconSizeSmall,
                                  child: Image.asset(Images.cash),
                                ),
                              ]),
                            ),
                          ]),
                          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Flexible(child: Text('this_trip_is'.tr, style: textRegular.copyWith(color: Theme.of(context).hintColor))),

                            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                            if(rideController.finalFare != null && rideController.finalFare!.currentStatus != null)
                              Text(rideController.finalFare!.currentStatus!.capitalize!,
                                style: textSemiBold.copyWith(color: Theme.of(context).hintColor),
                              ),
                          ]),

                          (rideController.finalFare != null) ?
                          Padding(padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
                            child: Column(children: [
                              Text(
                                PriceConverter.convertPrice(
                                  rideController.finalFare!.paidFare! + double.parse(paymentController.tipAmount),
                                ),
                                style: textBold.copyWith(fontSize: Dimensions.fontSizeOverLarge,
                                  color: Theme.of(context).accentTextColor,
                                ),
                              ),

                              if(double.parse(paymentController.tipAmount) > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: Dimensions.paddingSizeExtraSmall),
                                  child: Text('( ${'tips_added'.tr} )', style: textRegular.copyWith(
                                    color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall,
                                  )),
                                ),
                            ]),
                          ) : const SizedBox(),

                          Text('your_trip_cost'.tr, style: textRegular.copyWith(
                            color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeSmall,
                          )),
                          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                            ),
                            child: Column(children: [
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
                                itemCount: paymentController.paymentTypeList.length,
                                itemBuilder: (context, index){
                                  return PaymentTypeItem(
                                    title: paymentController.paymentTypeList[index],
                                    index: index,
                                    selectedIndex: paymentController.paymentTypeIndex,
                                  );
                                },
                              ),

                              paymentController.paymentTypeIndex == 1 ?
                              Padding(
                                padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 0,
                                  Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
                                ),
                                child: SizedBox(height: 105, child: ListView.builder(
                                  itemCount: paymentController.paymentGateways?.length,
                                  padding: EdgeInsets.zero,
                                  scrollDirection: Axis.horizontal,
                                  itemBuilder: (context, index){
                                    return DigitalCardPaymentWidget(
                                      digitalPaymentModel: paymentController.paymentGateways![index],
                                      index: index,
                                    );
                                  },
                                )),
                              ) : const SizedBox(),

                              paymentController.paymentTypeIndex == 1 ?
                              Container(width: double.infinity,
                                margin: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 0,
                                  Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
                                ),
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(
                                  Dimensions.paddingSizeExtraSmall,
                                ),
                                    border: Border.all(width: .5,
                                      color: Theme.of(context).primaryColor.withValues(alpha:.9),
                                    ),
                                ),
                                child: Row(children: [
                                  Expanded(child: SizedBox(child: Padding(
                                    padding: EdgeInsetsDirectional.only(start: Dimensions.paddingSizeExtraSmall),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal:Dimensions.iconSizeSmall,
                                        vertical: Dimensions.paddingSizeSmall,
                                      ),
                                      child: Text(
                                        (paymentController.tipAmount == '0' ||
                                            paymentController.tipAmount.isEmpty) ?
                                        'give_tips'.tr :
                                        '${'tips'.tr}: ${PriceConverter.convertPrice(
                                            double.parse(paymentController.tipAmount))}',
                                        style: textRobotoMedium.copyWith(color: Theme.of(context).primaryColorDark),
                                      ),
                                    ),
                                  ))),

                                  const SizedBox(width: Dimensions.paddingSizeSmall),
                                  InkWell(
                                    onTap: () => showDialog(barrierDismissible: false,
                                      context: context, builder: (_) => const TipsWidget(),
                                    ),
                                    child: Container(
                                      padding:const EdgeInsets.symmetric(
                                        horizontal: Dimensions.paddingSizeSmall,
                                        vertical: Dimensions.paddingSizeSmall,
                                      ),
                                      margin:const  EdgeInsets.all(Dimensions.paddingSizeSmall),
                                      decoration: BoxDecoration(color: Theme.of(context).primaryColor.withValues(alpha:.35),
                                        borderRadius:const BorderRadius.all(
                                            Radius.circular(Dimensions.paddingSizeSmall)),
                                      ),
                                      child: Center(child: Text(
                                        (paymentController.tipAmount == '0' || paymentController.tipAmount.isEmpty) ?
                                        'add_tips'.tr : 'change'.tr, style: textBold.copyWith(
                                        color: Theme.of(context).primaryColorDark,
                                        fontSize: Dimensions.fontSizeDefault,
                                      ),
                                      )),
                                    ),
                                  ),
                                ]),
                              ) : const SizedBox(),
                            ]),
                          ),
                          const SizedBox(height: Dimensions.paddingSizeExtraLarge),

                          Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(initiallyExpanded: true,
                              tilePadding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
                              childrenPadding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 0,
                                Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                                side: BorderSide(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
                              ),
                              collapsedShape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                                side: BorderSide(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
                              ),
                              backgroundColor: Colors.transparent,
                              collapsedBackgroundColor: Colors.transparent,
                              iconColor: Theme.of(context).hintColor,
                              collapsedIconColor: Theme.of(context).hintColor,
                              title: Text('trip_details'.tr,
                                  style: textBold.copyWith(
                                    color: Theme.of(context).textTheme.bodyMedium?.color,
                                    fontSize: Dimensions.fontSizeDefault,
                                  )
                              ),
                              onExpansionChanged: (bool expanded){
                                setState(() {
                                  collapsed = expanded;
                                });
                              },
                              children: [
                                RouteWidget(
                                  totalDistance: rideController.finalFare?.actualDistance?.toString()??'0',
                                  fromAddress: rideController.tripDetails?.pickupAddress ?? rideController.finalFare?.pickupAddress ?? '',
                                  toAddress: rideController.tripDetails?.destinationAddress ?? rideController.finalFare?.destinationAddress ?? '',
                                  extraOneAddress: firstRoute,
                                  extraTwoAddress: secondRoute,
                                  entrance:  rideController.tripDetails?.entrance ?? rideController.finalFare?.entrance ?? '',
                                ),
                              ],
                            ),
                          ),
                        ]),
                      );

                    }),

                    Get.find<RideController>().finalFare != null ? Padding(
                      padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, 0,
                        Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
                      ),
                      child: Column(children: [
                        Align(alignment: AlignmentDirectional.centerStart, child: Text('billing_summery'.tr,
                          style: textBold.copyWith(
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                            fontSize: Dimensions.fontSizeDefault,
                          ),
                        )),
                        const SizedBox(height: Dimensions.paddingSizeSmall),

                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                            border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
                          ),
                          child: TripFareSummery(fromPayment: true,
                              tripFare: Get.find<RideController>().finalFare!.paidFare!,
                              fromParcel: widget.fromParcel,
                          ),
                        ),
                        const SizedBox(height: Dimensions.paddingSizeSmall),

                        ApplyCoupon(tripId: Get.find<RideController>().finalFare!.id!),
                      ]),
                    ) : const SizedBox(),

                  ]));
                }),
              );

          }),

          bottomNavigationBar: GetBuilder<PaymentController>(builder: (paymentController) {
            return GetBuilder<RideController>(builder: (rideController) {
            // "Pay now" stays disabled until this trip's fare is loaded, so it can't pay against a stale id.
            final bool fareReady = rideController.finalFare?.id != null && !rideController.isFinalFareLoading;
            return Container(color: Theme.of(context).cardColor, height: 80,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeDefault,
              ),

              child: paymentController.isLoading ?
              Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0,)) :
              ButtonWidget(buttonText: 'pay_now'.tr,
                radius: Dimensions.radiusDefault,
                onPressed: !fareReady ? null : () {
                  if(paymentController.paymentTypeIndex == 1 && paymentController.paymentGatewayIndex != -1)
                  {
                    // Route guard: a double tap must not push DigitalPaymentScreen twice.
                    if(_isDigitalPaymentOpen || Get.currentRoute == '/DigitalPaymentScreen') return;
                    _isDigitalPaymentOpen = true;
                    Get.to(() => DigitalPaymentScreen(
                      tripId: Get.find<RideController>().finalFare!.id!,
                      paymentMethod: paymentController.gateWay,
                      fromParcel: widget.fromParcel,
                      tips: paymentController.tipAmount,
                    ))?.whenComplete(() => _isDigitalPaymentOpen = false);

                  }
                  if(paymentController.paymentTypeIndex == 1 && paymentController.paymentGatewayIndex == -1)
                  {
                    showCustomSnackBar('select_payment_method'.tr);
                  }else if(paymentController.paymentTypeIndex == 0 || paymentController.paymentTypeIndex == 2) {
                    if(Get.find<RideController>().finalFare != null){
                      paymentController.paymentSubmit(Get.find<RideController>().finalFare!.id!,
                        paymentController.paymentTypeList[paymentController.paymentTypeIndex],
                        fromParcel: widget.fromParcel,
                      );
                    }
                  }
                },
              ),
            );
            });
          }),
        ),
      ),
    );
  }
}
