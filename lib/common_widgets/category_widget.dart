import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/home/domain/models/categoty_model.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/set_destination/screens/set_destination_screen.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/word_wrap_label.dart';

class CategoryWidget extends StatelessWidget {
  final Category category;
  final bool? isSelected;
  final int index;
  final Function (void)? onTap;
  const CategoryWidget({
    super.key, required this.category, this.isSelected,
    required this.index,this.onTap
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if(category.name == 'Shared Trip'){
          Get.to(() => const SetDestinationScreen(rideType: RideType.shared));
        }else if (category.name == 'Scheduled Trip'){
          Get.to(() => const SetDestinationScreen(rideType: RideType.scheduled));
        }else{
          Get.to(() => const SetDestinationScreen());
        }
      },
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(
          height: isSelected != null ? 80 : 70,
          width: isSelected != null ? 80 : 70,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            color:  (isSelected != null && isSelected!) ? Theme.of(context).primaryColor.withValues(alpha:0.8)
                : Theme.of(context).hintColor.withValues(alpha:0.1),
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
          margin: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraSmall),
          child: Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: ImageWidget(
                image: '${category.image}',
                height: Get.height,
              ),
            ),

            AppImage(Images.offerIcon,height: 16,width: 16, color: (isSelected ?? false) ? Theme.of(context).cardColor : null)
          ]),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        SizedBox(
          width: 70,
          child: WordWrapLabel(
            category.name ?? '',
            style: textSemiBold.copyWith(
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha:0.8),
              fontSize: Dimensions.fontSizeSmall,
            ),
          ),
        ),
      ]),
    );
  }
}