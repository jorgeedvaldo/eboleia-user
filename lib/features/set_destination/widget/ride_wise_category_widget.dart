import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/home/domain/models/categoty_model.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/word_wrap_label.dart';

class RideWiseCategoryWidget extends StatelessWidget {
  final Category category;
  final bool? isSelected;
  final int index;
  final Function (void)? onTap;
  const RideWiseCategoryWidget({
    super.key, required this.category, this.isSelected,
    required this.index,this.onTap
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.find<RideController>().setRideCategoryIndex(index);
      },
      child: SizedBox(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(height: isSelected != null ? 80 : 70, width: isSelected != null ? 80 : 70,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            color:  (isSelected != null && isSelected!) ? Theme.of(context).primaryColor.withValues(alpha:0.8)
                : Theme.of(context).hintColor.withValues(alpha:0.1),
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
          margin: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeSmall),
          child: Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              child: ImageWidget(
                image: '${category.image}',
                height: Get.height,
              ),
            ),

            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow:(isSelected ?? false) ? [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 1))] : null,
              ),
              child: AppImage(Images.offerIcon,height: 16,width: 16, color: (isSelected ?? false) ? Theme.of(context).cardColor : null),
            ),
          ]),
        ),
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),

        // As wide as the tile; wraps between words only and shrinks a word that is too long.
        SizedBox(
          width: isSelected != null ? 80 : 70,
          child: WordWrapLabel(
            category.name??'',
            style: textSemiBold.copyWith(
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha:0.8),
              fontSize: Dimensions.fontSizeSmall,
            ),
          ),
        ),
      ])),
    );
  }
}