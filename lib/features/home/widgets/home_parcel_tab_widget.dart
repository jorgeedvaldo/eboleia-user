import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ride_sharing_user_app/helper/text_scale_helper.dart';
import 'package:ride_sharing_user_app/helper/extensin_helper.dart';

class HomeParcelTabWidget extends StatelessWidget {
  const HomeParcelTabWidget({super.key});

  void _openParcel({int? categoryIndex}) {
    final config = Get.find<ConfigController>().config;
    final parcelController = Get.find<ParcelController>();

    if(config?.maintenanceMode != null &&
        config!.maintenanceMode!.maintenanceStatus == 1 &&
        config.maintenanceMode!.selectedMaintenanceSystem!.userApp == 1) {
      showCustomSnackBar('maintenance_mode_on_for_parcel'.tr, isError: true);
    } else if(parcelController.parcelCategoryList == null || parcelController.parcelCategoryList!.isEmpty) {
      showCustomSnackBar('no_parcel_category_found'.tr);
    } else {
      Get.find<RideController>().initData();
      Get.find<LocationController>().initAddLocationData();
      Get.find<LocationController>().initParcelData();
      parcelController.initParcelData();
      Get.find<MapController>().initializeData();
      Get.find<CategoryController>().setCouponFilterIndex('parcel', isUpdate: false);
      if(categoryIndex != null) {
        parcelController.updateParcelCategoryIndex(categoryIndex);
      }
      parcelController.updateTabControllerIndex(0);
      parcelController.updateParcelState(ParcelDeliveryState.initial);
      Get.to(() => const MapScreen(fromScreen: MapScreenType.parcel));
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color titleColor = Theme.of(context).textTheme.bodyMedium!.color!;
    final Color subTitleColor = Theme.of(context).hintColor;

    return GetBuilder<ParcelController>(builder: (parcelController) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: Dimensions.paddingSizeLarge, bottom: 100),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('fast_delivery_easy_sending'.tr,
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeTwenty, color: titleColor, height: 1.1, letterSpacing: -0.8),
                ),
                const SizedBox(height: Dimensions.paddingSizeSmall),

                Text('send_parcel_few_simple_steps'.tr,
                  style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: subTitleColor),
                ),
              ])),
              const SizedBox(width: Dimensions.paddingSizeSmall),

              AppImage(Images.parcelHomeHero, width: 88, height: 88),
            ]),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

          Divider(height: 2, thickness: 2, color: Theme.of(context).hintColor.withValues(alpha: 0.1)),
          const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
            child: InkWell(
              onTap: () => _openParcel(),
              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSize),
                decoration: BoxDecoration(
                  color: Get.isDarkMode ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
                ),
                child: Row(children: [
                  AppImage(Images.parcelSendInstantly, width: 40, height: 40),
                  const SizedBox(width: Dimensions.paddingSizeSmall),

                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('send_parcel_instantly'.tr,
                      style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: titleColor, letterSpacing: -0.48),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeThree),

                    Text('send_parcel_fast_and_safely'.tr,
                      style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: subTitleColor),
                    ),
                  ])),

                  Icon(Icons.arrow_forward_ios_rounded, size: 16, color: subTitleColor),
                ]),
              ),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeExtremeLarge),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
            child: Text('select_your_parcel_type'.tr,
              style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault, color: titleColor),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),

          SizedBox(height: context.textScaledHeight(100, textHeight: 15), child: parcelController.parcelCategoryList == null ?
            const _ParcelTypeShimmer() :
            parcelController.parcelCategoryList!.isEmpty ?
            Center(child: Text('no_parcel_category_found'.tr)) :
            ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              itemCount: parcelController.parcelCategoryList!.length,
              separatorBuilder: (_, __) => const SizedBox(width: Dimensions.paddingSize),
              itemBuilder: (context, index) {
                final category = parcelController.parcelCategoryList![index];

                return InkWell(
                  onTap: () => _openParcel(categoryIndex: index),
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  child: SizedBox(width: 70, child: Column(children: [
                    Container(
                      height: 70, width: 70,
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      decoration: BoxDecoration(
                        color: context.customThemeColors.tileColor,
                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
                        child: ImageWidget(
                          image: '${Get.find<ConfigController>().config?.imageBaseUrl?.parcel}/${category.image}',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: Dimensions.paddingSizeSeven),

                    Text(category.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: textMedium.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: parcelController.selectedParcelCategory == index ? titleColor : subTitleColor,
                      ),
                    ),
                  ])),
                );
              },
            ),
          ),
        ]),
      );
    });
  }
}

class _ParcelTypeShimmer extends StatelessWidget {
  const _ParcelTypeShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(width: Dimensions.paddingSize),
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: context.customThemeColors.shimmerBaseColor, highlightColor: context.customThemeColors.shimmerHighlightColor,
        child: Column(children: [
          Container(height: 70, width: 70, decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          )),
          const SizedBox(height: Dimensions.paddingSizeSeven),
          Container(height: 12, width: 50, color: Colors.white),
        ]),
      ),
    );
  }
}
