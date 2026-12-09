import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/set_destination/widget/ride_wise_category_widget.dart';

class RideCategoryWidget extends StatelessWidget {
  final Function(void)? onTap;
  const RideCategoryWidget({super.key,this.onTap});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
        return GetBuilder<CategoryController>(builder: (categoryController) {
            return
              categoryController.tripWiseCategoryList != null ?
              categoryController.tripWiseCategoryList!.isNotEmpty ?
              // Row in a horizontal scroll view: as tall as the tallest tile, so two-line
              // names fit at any text size.
              SizedBox(width: Get.width, child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for(int index = 0; index < categoryController.tripWiseCategoryList!.length; index++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 5.0),
                      child: RideWiseCategoryWidget(index: index,
                        category: categoryController.tripWiseCategoryList![index],
                        isSelected: rideController.rideCategoryIndex == index,onTap: onTap,
                      ),
                    ),
                ]),
              )) :
              Center(child: Text('no_category_found'.tr)) :
              Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0));
          }
        );
      });
  }
}
