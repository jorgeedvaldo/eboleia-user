import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/category_widget.dart';
import 'package:ride_sharing_user_app/features/home/controllers/category_controller.dart';
import 'package:ride_sharing_user_app/features/home/widgets/category_shimmer.dart';

class CategoryView extends StatelessWidget {
  const CategoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<CategoryController>(builder: (categoryController){
      if(categoryController.allCategoryList == null) {
        return const SizedBox(height: 110, child: CategoryShimmer());
      }
      if(categoryController.allCategoryList!.isEmpty) {
        return const SizedBox();
      }
      // A Row in a horizontal scroll view instead of a fixed-height ListView: the strip is as
      // tall as its tallest tile, so two-line names ('Scheduled Trip') fit at any text size.
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for(int index = 0; index < categoryController.allCategoryList!.length; index++)
            CategoryWidget(index: index, category: categoryController.allCategoryList![index]),
        ]),
      );
    });
  }
}
