import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_text_field.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/auth/widgets/test_field_title.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/location/view/pick_map_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/parcel_category_screen.dart';
import 'package:ride_sharing_user_app/features/parcel/widgets/parcel_info_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/route_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class SenderReceiverInfoWidget extends StatefulWidget {
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const SenderReceiverInfoWidget({super.key, required this.expandableKey});

  @override
  State<SenderReceiverInfoWidget> createState() => _SenderReceiverInfoWidgetState();
}
class _SenderReceiverInfoWidgetState extends State<SenderReceiverInfoWidget> {
  final GlobalKey _parcelWeightKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ParcelController>(builder: (parcelController) {
      return GetBuilder<RideController>(builder: (rideController) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const ParcelCategoryView(isDetails: true),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          TextFieldTitle(title: 'parcel_weight'.tr, textOpacity: 0.8),

          CustomTextField(
            key: _parcelWeightKey,
            prefixIcon: Images.editProfilePhone,
            borderRadius: 20,
            showBorder: true,
            hintText: '${'parcel_weight_hint'.tr} ${Get.find<ConfigController>().config?.parcelWeightUnit}',
            fillColor: _showErrorWeightCapacity() ?
              Theme.of(context).colorScheme.error.withValues(alpha:0.04) :
              Theme.of(context).cardColor,
            controller: parcelController.parcelWeightController,
            focusNode: parcelController.parcelWeightNode,
            inputType: TextInputType.number,
            inputAction: TextInputAction.done,
            isAmount: true,
            prefix: false,
            onTap: () => _onParcelWeightTap(parcelController),
            focusBorderColor: _showErrorWeightCapacity() ? Theme.of(context).colorScheme.error : null,
            onChanged: (_) => setState(() {}),
          ),

          if(_showErrorWeightCapacity())
            Align(alignment: AlignmentDirectional.centerEnd, child: Padding(
              padding: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
              child: Text(
                'Max Capacity ${Get.find<ConfigController>().config?.maximumParcelWeightCapacity} Kg',
                style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).colorScheme.error),
              ),
            )),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall + 4),
            decoration: BoxDecoration(
              color: Get.isDarkMode ? Theme.of(context).cardColor : const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(height: 38,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                ),
                child: TabBar(
                  padding: EdgeInsets.zero,
                  dividerHeight: 0,
                  indicatorSize: TabBarIndicatorSize.tab,
                  controller: parcelController.tabController,
                  unselectedLabelColor: Theme.of(context).hintColor,
                  labelColor: Colors.white,
                  labelStyle: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall),
                  unselectedLabelStyle: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall),
                  indicator: BoxDecoration(color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
                  tabs: [
                    Tab(text: 'sender_info'.tr),
                    Tab(text: 'receiver_info'.tr),
                  ],
                  onTap: (index) {
                    parcelController.updateTabControllerIndex(index);

                    if(index != 0) {
                      if(parcelController.getReceiverCountryDialCode == null) {
                        parcelController.onChangeReceiverCountryCode(parcelController.getSenderCountryCode);
                      }
                    }
                  },
                ),
              ),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              ParcelInfoWidget(isSender: parcelController.tabController.index == 0, expandableKey: widget.expandableKey),
            ]),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          rideController.isEstimate ?
          Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0)) :
          ButtonWidget(
            buttonText: 'next'.tr,
            backgroundColor: _showErrorWeightCapacity() ? Theme.of(context).hintColor : null,
            onPressed: () => _onNext(parcelController, rideController),
          ),
        ]);
      });
    });
  }

  void _onNext(ParcelController parcelController, RideController rideController) {
    PhoneNumber senderNumber = PhoneNumber.parse('${parcelController.getSenderCountryCode}${parcelController.senderContactController.text}');

    if(parcelController.tabController.index == 0) {
      if(parcelController.senderContactController.text.isEmpty){
        showCustomSnackBar('enter_sender_contact_number'.tr);
        FocusScope.of(context).requestFocus(parcelController.senderContactNode);

      }else if(!senderNumber.isValid(type: PhoneNumberType.mobile)) {
        showCustomSnackBar('enter_valid_contact_number'.tr);
        FocusScope.of(context).requestFocus(parcelController.senderContactNode);

      }else if(parcelController.senderNameController.text.isEmpty){
        showCustomSnackBar('enter_sender_name'.tr);
        FocusScope.of(context).requestFocus(parcelController.senderNameNode);
        parcelController.focusOnBottomSheet(widget.expandableKey);

      } else if(parcelController.senderAddressController.text.isEmpty){
        showCustomSnackBar('enter_sender_address'.tr);
        RouteHelper.goPageAndHideTextField(context, PickMapScreen(
          type: LocationType.senderLocation,
          address: Get.find<LocationController>().parcelSenderAddress,
        ));

      }else {
        rideController.setPickupNote();
        parcelController.updateTabControllerIndex(1);

        if(parcelController.getReceiverCountryDialCode == null) {
          parcelController.onChangeReceiverCountryCode(parcelController.getSenderCountryCode);
        }
      }
    }
    else {
      PhoneNumber receiverNumber = PhoneNumber.parse('${parcelController.getReceiverCountryDialCode}${parcelController.receiverContactController.text}');

      if(parcelController.receiverContactController.text.isEmpty){
        showCustomSnackBar('enter_receiver_contact_number'.tr);
        FocusScope.of(context).requestFocus(parcelController.receiverContactNode);

      }else if(!receiverNumber.isValid(type: PhoneNumberType.mobile)){
        showCustomSnackBar('enter_valid_contact_number'.tr);
        FocusScope.of(context).requestFocus(parcelController.receiverContactNode);

      } else if(parcelController.receiverNameController.text.isEmpty){
        showCustomSnackBar('enter_receiver_name'.tr);
        FocusScope.of(context).requestFocus(parcelController.receiverNameNode);
        parcelController.focusOnBottomSheet(widget.expandableKey);

      } else if(parcelController.receiverAddressController.text.isEmpty){
        showCustomSnackBar('enter_receiver_address'.tr);
        RouteHelper.goPageAndHideTextField(context, PickMapScreen(
          type: LocationType.receiverLocation,
          address: Get.find<LocationController>().parcelReceiverAddress,
        ));

      }else if(parcelController.senderContactController.text.isEmpty){
        showCustomSnackBar('enter_sender_contact_number'.tr);

      }else if(parcelController.senderNameController.text.isEmpty){
        showCustomSnackBar('enter_sender_name'.tr);

      } else if(parcelController.senderAddressController.text.isEmpty){
        showCustomSnackBar('enter_sender_address'.tr);
        parcelController.updateTabControllerIndex(0);
        RouteHelper.goPageAndHideTextField(context, PickMapScreen(
          type: LocationType.senderLocation,
          address: Get.find<LocationController>().parcelSenderAddress,
        ));

      }else if(parcelController.parcelWeightController.text.trim().isEmpty) {
        FocusScope.of(context).requestFocus(parcelController.parcelWeightNode);
        parcelController.focusOnBottomSheet(widget.expandableKey);
        showCustomSnackBar('parcel_weight_is_required'.tr);

      }else if(_showErrorWeightCapacity()){
        setState(() {});

      }else {
        rideController.setPickupNote();
        Get.find<MapController>().notifyMapController();
        rideController.getEstimatedFare(true).then((value) {
          if(value.statusCode == 200) {
            parcelController.updateParcelState(ParcelDeliveryState.parcelInfoDetails);
            parcelController.updateParcelDetailsStatus();
          }
        });
      }
    }
  }

  bool _showErrorWeightCapacity(){
    final config = Get.find<ConfigController>().config;
    if(config?.maximumParcelWeightStatus ?? false){
      return (config?.maximumParcelWeightCapacity ?? 0) <
          (double.tryParse(Get.find<ParcelController>().parcelWeightController.text.trim()) ?? 0);
    }
    return false;
  }

  /// Moves the sheet only as far as the weight field needs to be fully in view: a
  /// full expand with the keyboard open pushes this field above the top of the sheet.
  Future<void> _onParcelWeightTap(ParcelController parcelController) async {
    // Measure once the keyboard is up, since it may cover the field.
    await Future.delayed(const Duration(milliseconds: 500));
    if(mounted && parcelController.parcelWeightNode.hasFocus) {
      widget.expandableKey.currentState?.expandBy(_parcelWeightHiddenOffset(), duration: 200);
    }
  }

  /// How far the sheet must move up (down if negative) to show the whole weight field.
  double _parcelWeightHiddenOffset() {
    final RenderBox? fieldBox = _parcelWeightKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? sheetBox = widget.expandableKey.currentContext?.findRenderObject() as RenderBox?;
    if(fieldBox == null || sheetBox == null) {
      return 0;
    }

    final Rect field = fieldBox.localToGlobal(Offset.zero) & fieldBox.size;
    final Rect sheet = sheetBox.localToGlobal(Offset.zero) & sheetBox.size;
    final double keyboardTop = MediaQuery.of(context).size.height - MediaQuery.of(context).viewInsets.bottom;
    final double visibleBottom = keyboardTop < sheet.bottom ? keyboardTop : sheet.bottom;

    if(field.top < sheet.top) {
      return field.top - sheet.top - Dimensions.paddingSizeDefault;
    }else if(field.bottom > visibleBottom) {
      return field.bottom - visibleBottom + Dimensions.paddingSizeDefault;
    }
    return 0;
  }

}
