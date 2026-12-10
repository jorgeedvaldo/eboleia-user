import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/features/home/widgets/banner_view.dart';
import 'package:ride_sharing_user_app/features/home/widgets/best_offers_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/category_view.dart';
import 'package:ride_sharing_user_app/features/home/widgets/coupon_home_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_map_view.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_parcel_tab_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_tab_bar_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_search_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_referral_view_widget.dart';
import 'package:ride_sharing_user_app/features/my_offer/controller/offer_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/screens/parcel_list_view_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/driver_request_dialog.dart';
import 'package:ride_sharing_user_app/features/ride/screens/ride_list_view_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/features/splash/domain/models/config_model.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/address/controllers/address_controller.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/home/controllers/banner_controller.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_my_address.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/body_widget.dart';

import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  JustTheController rideShareToolTip = JustTheController();
  JustTheController parcelDeliveryToolTip = JustTheController();
  int _selectedTab = 0;


  String greetingMessage() {
    var timeNow = DateTime.now().hour;
    if (timeNow <= 12) {
      return 'good_morning'.tr;
    } else if ((timeNow > 12) && (timeNow <= 16)) {
      return 'good_afternoon'.tr;
    } else if ((timeNow > 16) && (timeNow < 20)) {
      return 'good_evening'.tr;
    } else {
      return 'good_night'.tr;
    }
  }

  @override
  void initState() {
    super.initState();
    Get.find<AddressController>().updateLastLocation();
    // Tab switches rebuild HomeScreen; only reload when the last load is older than the throttle.
    if(Get.find<BottomMenuController>().shouldLoadTab(0)) {
      loadData();
    }
  }

  @override
  void dispose() {
    rideShareToolTip.dispose();
    parcelDeliveryToolTip.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    if(index == _selectedTab) return;
    setState(() => _selectedTab = index);
    if(index == 1) {
      Get.find<ParcelController>().getParcelCategoryList(notify: true);
    }
  }

  bool clickedMenu = false;
  Future<void> loadData({bool isReload = false}) async{
    Get.find<BottomMenuController>().markTabLoaded(0);

    if(isReload) {
      Get.find<ConfigController>().getConfigData();
    }

    Get.find<ParcelController>().getUnpaidParcelList();
    Get.find<BannerController>().getBannerList();
    Get.find<CategoryController>().getAllCategoryList();
    Get.find<AddressController>().getAddressList(1);
    Get.find<CategoryController>().setCouponFilterIndex('all', isUpdate: false);
    Get.find<OfferController>().getOfferList(1);

    if(Get.find<ProfileController>().profileModel == null){
      Get.find<ProfileController>().getProfileInfo();
    }

    // These four calls are independent of each other; each follow-up only uses its own result.
    final RideController rideController = Get.find<RideController>();
    final ParcelController parcelController = Get.find<ParcelController>();
    final Address? userAddress = Get.find<LocationController>().getUserAddress();
    // The home address line stays empty while the saved location has no address; retry it.
    Get.find<LocationController>().retryMissingAddress();

    await Future.wait([
      rideController.getRunningRideList().then((_) {
        for(var element in rideController.runningRideList?.data ?? []){
          if(element.bookingId != null) {
            PusherHelper().pusherDriverStatus(element.bookingId!);
          }
        }
      }),

      rideController.getCurrentRegularRide().then((_) {
        if(rideController.rideDetails?.id != null){
          rideController.getBiddingList(rideController.rideDetails!.id!, 1);
        }else{
          rideController.clearBiddingList();
        }
      }),

      parcelController.getRunningParcelList().then((_) {
        for (var element in parcelController.runningParcelList) {
          if(element.bookingId != null) {
            PusherHelper().pusherDriverStatus(element.bookingId!);
          }
        }
      }),

      if(userAddress?.latitude != null && userAddress?.longitude != null)
        rideController.getNearestDriverList(userAddress!.latitude!.toString(), userAddress.longitude!.toString()),
    ]);

    Get.find<RideController>().toggleShowDriverNearByTooltip(false);
    Get.find<RideController>().toggleShowDriverVerificationTooltip(false);

    HomeScreenHelper.checkMaintanceMode();
  }


  @override
  Widget build(BuildContext context) {
    ConfigModel? config = Get.find<ConfigController>().config;

    return Scaffold(
      body: GetBuilder<ProfileController>(builder: (profileController) {
        return GetBuilder<RideController>(builder: (rideController) {
          return GetBuilder<ParcelController>(builder: (parcelController) {
            return BodyWidget(
              appBar: AppBarWidget(
                title: '${greetingMessage()}, ${profileController.customerFirstName()}',
                showBackButton: false, isHome: true, fontSize: Dimensions.fontSizeLarge,
              ),
              body: Container(
                color: Get.isDarkMode ? const Color(0xFF1A1A1A) : const Color(0xFFF2F2F2),
                child: Column(children: [
                  HomeTabBarWidget(selectedIndex: _selectedTab, onChanged: _onTabChanged),

                  Expanded(child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(_selectedTab == 1 ? 24 : 0),
                        topRight: Radius.circular(_selectedTab == 0 ? 24 : 0),
                      ),
                    ),
                    child: _selectedTab == 0 ? RefreshIndicator(
                      onRefresh: () async {
                        await loadData(isReload: true);
                      },
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(child: Column(children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top:Dimensions.paddingSize,start: Dimensions.paddingSize,
                                end: Dimensions.paddingSize,
                              ),
                              child: Column(children: [
                                const HomeSearchWidget(),

                                const Padding(
                                  padding: EdgeInsets.only(top:Dimensions.paddingSize),
                                  child: CategoryView(),
                                ),
                              ]),
                            ),
                            const SizedBox(height:Dimensions.paddingSizeDefault),

                            const HomeMyAddress(addressPage: AddressPage.home),
                            const SizedBox(height:Dimensions.paddingSizeSmall),

                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: Dimensions.paddingSize,
                                end: Dimensions.paddingSize,
                              ),
                              child: const BannerView(),
                            ),

                            const Padding(
                              padding: EdgeInsetsDirectional.only(
                                start: Dimensions.paddingSize,
                                end: Dimensions.paddingSize,
                              ),
                              child: HomeMapView(title: 'rider_around_you'),
                            ),

                            if(config?.referralEarningStatus ?? false)
                              const HomeReferralViewWidget(),

                            const BestOfferWidget(),

                            const HomeCouponWidget(),

                            const SizedBox(height: 100)
                          ])),
                        ],
                      ),
                    ) : RefreshIndicator(
                      onRefresh: () async {
                        await Get.find<ParcelController>().getParcelCategoryList(notify: true);
                      },
                      child: const HomeParcelTabWidget(),
                    ),
                  )),
                ]),
              ),
            );
          });
        });
      }),
      floatingActionButton: GetBuilder<RideController>(builder: (rideController){
        if(Get.find<ConfigController>().isShowToolTips){
          showToolTips();
        }
        return Column(mainAxisSize:MainAxisSize.min, children: [
          (Get.find<ParcelController>().parcelListModel?.totalSize ?? 0) > 0 ?
          Padding(
            padding: EdgeInsets.only(
                bottom:rideController.biddingList.isEmpty && ((rideController.runningRideList?.data?.length ?? 0) == 0) ? Get.height * 0.08 : 0
            ),
            child: JustTheTooltip(
              backgroundColor: Get.isDarkMode ?
              Theme.of(context).primaryColor :
              Theme.of(context).textTheme.bodyMedium!.color,
              controller: parcelDeliveryToolTip,
              preferredDirection: AxisDirection.right,
              tailLength: 10,
              tailBaseWidth: 20,
              content: Container(width: 150,
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                child: Text(
                  'parcel_delivery'.tr,
                  style: textRegular.copyWith(
                    color: AppColors.secondary, fontSize: Dimensions.fontSizeDefault,
                  ),
                ),
              ),
              child: InkWell(
                onTap: ()=> Get.to(()=> const ParcelListViewScreen(title: 'ongoing_parcel_list')),
                child: Stack(children: [
                  Container(height: 38,width: 38,
                    padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                    margin: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).primaryColor
                    ),
                    child: AppImage(Images.parcelDeliveryIcon),
                  ),

                  Positioned(right: 0,top: 0,
                    child: Container(height: 20,width: 20,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).cardColor
                      ),

                      child: Center(
                        child: Container(height: 18,width: 18,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).colorScheme.error
                          ),
                          child: Center(child: Text(
                            '${Get.find<ParcelController>().parcelListModel?.totalSize}',
                            style: textRegular.copyWith(color: AppColors.secondary,fontSize: Dimensions.fontSizeSmall),
                          )),
                        ),
                      ),
                    ),
                  )
                ]),
              ),
            ),
          ) :
          const SizedBox(),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          (rideController.runningRideList?.data?.length ?? 0) > 0 ?
          Padding(
            padding: EdgeInsets.only(bottom: rideController.biddingList.isEmpty ? Get.height * 0.08 : 0),
            child: JustTheTooltip(
              backgroundColor: Get.isDarkMode ?
              Theme.of(context).primaryColor :
              Theme.of(context).textTheme.bodyMedium!.color,
              controller: rideShareToolTip,
              preferredDirection: AxisDirection.right,
              tailLength: 10,
              tailBaseWidth: 20,
              content: Container(width: 100,
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                child: Text(
                  'ride_share'.tr,
                  style: textRegular.copyWith(
                    color: AppColors.secondary, fontSize: Dimensions.fontSizeDefault,
                  ),
                ),
              ),
              child: InkWell(
                onTap: ()=> Get.to(()=> const RideListViewScreen()),
                child: Stack(children: [
                  Container(height: 38,width: 38,
                    padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                    margin: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).primaryColor
                    ),
                    child: AppImage(Images.rideShareIcon),
                  ),

                  Positioned(right: 0,top: 0,
                    child: Container(height: 20,width: 20,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).cardColor
                      ),

                      child: Center(
                        child: Container(height: 18,width: 18,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).colorScheme.error
                          ),
                          child: Center(child: Text(
                            '${rideController.runningRideList?.data?.length}',
                            style: textRegular.copyWith(color: AppColors.secondary,fontSize: Dimensions.fontSizeSmall),
                          )),
                        ),
                      ),
                    ),
                  )
                ]),
              ),
            ),
          ) :
          const SizedBox(),

          rideController.biddingList.isNotEmpty ?
          Padding(
            padding: EdgeInsets.only(bottom: Get.height * 0.08),
            child: InkWell(
              onTap: (){
                if(!rideController.isBiddingLoading){
                  rideController.getBiddingList(
                      rideController.rideDetails!.id!, 1
                  ).then((value) {
                    if(rideController.biddingList.isNotEmpty){

                      Get.materialDialog(
                          barrierDismissible: true,
                          barrierColor: Colors.black.withValues(alpha:0.5),
                          transitionDuration: const Duration(milliseconds: 500),
                          DriverRideRequestDialog(tripId: Get.find<RideController>().rideDetails!.id!)
                      );
                    }
                  });
                }
              },
              child: Stack(children: [
                Container(height: 38,width: 38,
                  padding: EdgeInsets.all(Dimensions.paddingSizeSeven),
                  margin: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).primaryColor
                  ),
                  child: AppImage(Images.biddingIcon),
                ),

                Positioned(right: 0,top: 6,
                  child: Container(height: 12,width: 12,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).cardColor
                    ),
                    child: Center(child: Container(
                      height: 10,width: 10,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.error
                      ),
                    )),
                  ),
                )
              ]),
            ),
          ) :
          const SizedBox()
        ]);
      }),
    );
  }

  void showToolTips(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      Future.delayed(const Duration(seconds: 1)).then((_){
        int ridingCount = (Get.find<RideController>().runningRideList?.data?.length ?? 0);
        int parcelCount = Get.find<ParcelController>().parcelListModel?.totalSize ?? 0;
        if(ridingCount > 0){
          rideShareToolTip.showTooltip();
          Get.find<ConfigController>().hideToolTips();
          Future.delayed(const Duration(seconds: 5)).then((_){
            rideShareToolTip.hideTooltip();
          });
        }

        if(parcelCount > 0){
          parcelDeliveryToolTip.showTooltip();
          Get.find<ConfigController>().hideToolTips();
          Future.delayed(const Duration(seconds: 5)).then((_){
            parcelDeliveryToolTip.hideTooltip();
          });
        }

      });
    });
  }

}




