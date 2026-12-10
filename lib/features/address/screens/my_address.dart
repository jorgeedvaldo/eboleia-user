import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/no_data_widget.dart';
import 'package:ride_sharing_user_app/features/address/screens/add_new_address.dart';
import 'package:ride_sharing_user_app/features/address/controllers/address_controller.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class MyAddressScreen extends StatefulWidget {
  const MyAddressScreen({super.key});

  @override
  State<MyAddressScreen> createState() => _MyAddressScreenState();
}

class _MyAddressScreenState extends State<MyAddressScreen> {

  @override
  void initState() {
    super.initState();
    Get.find<AddressController>().getAddressList(1);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(

          appBar:AppBar(title: Text('my_address'.tr, style: textBold.copyWith(
              fontSize: Dimensions.fontSizeLarge,
              color: Theme.of(context).onHeaderColor), maxLines: 1,textAlign: TextAlign.start, overflow: TextOverflow.ellipsis),
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              toolbarHeight: 90,
              automaticallyImplyLeading: false,
              excludeHeaderSemantics: true,
              titleSpacing: 0,
              leading: IconButton(tooltip: 'back'.tr, icon: const Icon(Icons.arrow_back),
                color: Theme.of(context).onHeaderColor, onPressed: () => Get.back(),),),


          body: Container(height: Get.height,
              width: Dimensions.webMaxWidth,
              decoration:  BoxDecoration(borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(24), topLeft: Radius.circular(24)),
                  color: Theme.of(context).cardColor),
            child: GetBuilder<AddressController>(builder: (addressController) {
              return addressController.addressList != null ? addressController.addressList!.isNotEmpty ? Column(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height*0.78,
                    child: ListView.builder(
                      itemCount: addressController.addressList!.length,
                      shrinkWrap: true,
                      addRepaintBoundaries: false,
                      addAutomaticKeepAlives: false,
                      padding: EdgeInsets.zero,
                      itemBuilder: (context, index) => AddressCard(address: addressController.addressList![index]),
                    ),
                  ),
                ],
              ) : const NoDataWidget(title: 'no_address_found',) : Center(child: const AppLoader(size: 32));
            }),
          ),

        floatingActionButton: FloatingActionButton(
          backgroundColor: Theme.of(context).cardColor,
          child: Icon(Icons.add_circle, color: Theme.of(context).accentTextColor,size: Dimensions.iconSizeExtraLarge,),
          onPressed: () {
            Get.to(() =>  const AddNewAddress());
          }
        ),

      ),
    );
  }
}

class AddressCard extends StatelessWidget {
  final Address address;
  const AddressCard({super.key, required this.address});

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.fromLTRB(Dimensions.paddingSizeDefault, Dimensions.paddingSizeSmall, Dimensions.paddingSizeDefault, 0),
      child: Container(decoration: BoxDecoration(color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraLarge),
          border: Border.all(color: Theme.of(context).primaryColor.withValues(alpha:.25))),
        child: Padding(padding: const EdgeInsets.symmetric(vertical:Dimensions.paddingSizeDefault, horizontal: Dimensions.paddingSizeDefault),
          child: Row(children: [
            Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(100),
              border: Border.all(color: Theme.of(context).hintColor.withValues(alpha:0.5))),
              child: Padding(padding: const EdgeInsets.all(8.0),
                child: SizedBox(width: Dimensions.iconSizeLarge, child: AppImage(
                  address.addressLabel == 'home' ? Images.homeIcon : address.addressLabel == 'office'
                      ? Images.workIcon: Images.otherIcon,
                  color: Get.find<ThemeController>().darkTheme ? Theme.of(context).accentTextColor : Theme.of(context).hintColor,
                )),
              ),
            ),

            Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(address.addressLabel!.tr,
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge, color: Theme.of(context).accentTextColor)),
                Text(address.address!),
              ]),
            )),

            IconTapTarget(semanticLabel: 'edit'.tr,
              onTap: ()=> Get.to(() =>  AddNewAddress(address: address)),
              child: SizedBox(width: Dimensions.iconSizeLarge,
                child: AppImage(Images.editIcon)),
            ),
            const SizedBox(width: Dimensions.paddingSizeDefault),

            IconTapTarget(semanticLabel: 'delete'.tr, onTap: () {
              Get.materialBottomSheet(ConfirmationBottomsheetWidget(
                icon: Images.completeIcon,
                title: 'delete_address'.tr,
                description: 'are_you_sure_you_want_to_delete_address'.tr,
                iconColor: Theme.of(context).cardColor,
                onYesPressed: (){
                  Get.find<AddressController>().deleteAddress(address.id.toString());
                },
                onNoPressed: ()=> Get.back(),
              ));

            },
              child: SizedBox(width: Dimensions.iconSizeLarge, child: AppImage(Images.delete))),

          ]),
        ),
      ),
    );
  }
}
