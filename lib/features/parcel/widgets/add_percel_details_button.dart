import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/parcel/controllers/parcel_controller.dart';

import 'package:ride_sharing_user_app/core/theme/app_theme.dart';
class AddParcelDetailsButton extends StatefulWidget {
  const AddParcelDetailsButton({super.key});

  @override
  State<AddParcelDetailsButton> createState() => _AddParcelDetailsButtonState();
}

class _AddParcelDetailsButtonState extends State<AddParcelDetailsButton> {
  @override
  Widget build(BuildContext context) {
    return InkWell(onTap: (){
        Get.find<ParcelController>().updateParcelState(ParcelDeliveryState.initial);
        Get.find<MapController>().notifyMapController();
        },
      child: Column(children: [

        Container(decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusOverLarge),
            color: Theme.of(context).colorScheme.onPrimary.withValues(alpha:0.5)),
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault,vertical: Dimensions.paddingSizeSmall),


            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [AppImage(Images.parcelDetails,width: Dimensions.iconSizeMedium,),
                const SizedBox(width: Dimensions.paddingSizeSmall,),
                Text('add_product_details'.tr)]),


              Icon(Icons.arrow_forward_ios_outlined,color: Theme.of(context).accentTextColor,size: 16)])),
          const SizedBox(height: Dimensions.paddingSizeDefault,),
        ],
      ),
    );
  }
}
