import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ride_sharing_user_app/helper/extensin_helper.dart';

class CategoryShimmer extends StatelessWidget {
  const CategoryShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical : Dimensions.paddingSizeSmall),
      child: ListView.builder(
        itemCount: 5,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, item) => Shimmer.fromColors(
          baseColor: context.customThemeColors.shimmerBaseColor,
          highlightColor: context.customThemeColors.shimmerHighlightColor,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeSmall),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha:0.07),
                borderRadius: const BorderRadius.all(Radius.circular(Dimensions.radiusLarge)),
              ),
              child: Column(
                children:  [
                   const ImageWidget(
                     image: '',
                     radius: Dimensions.radiusDefault,
                     height: 50, width: 50,
                     placeholder: Images.carPlaceholder,
                   ),
                  const SizedBox(height: Dimensions.paddingSizeSmall,),
                  Padding(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSeven),
                    child: Container(width: 70, height: 5, color: Colors.white,),
                  ),


                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
