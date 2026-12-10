import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/features/home/widgets/voice_search_dialog.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/set_destination/screens/set_destination_screen.dart';

class HomeSearchWidget extends StatelessWidget {
  const HomeSearchWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Dimensions.searchBarSize,
      child: TextField(
        style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.8)),
        cursorColor: Theme.of(context).hintColor,
        autofocus: false,
        readOnly: true,
        // A button that looks like a field: it opens the destination screen and never takes
        // focus. A focused field makes the page scroll itself back to it whenever the window
        // metrics change (e.g. the keyboard of the previous screen closing) or focus is
        // restored on returning to Home.
        canRequestFocus: false,
        textAlignVertical: TextAlignVertical.center,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(

          // InputBorder? errorBorder,
          // InputBorder? focusedErrorBorder,
          // InputBorder? enabledBorder,

          contentPadding: const EdgeInsets.symmetric(
            horizontal :Dimensions.paddingSizeDefault,
            vertical:Dimensions.paddingSizeExtraSmall,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:  BorderSide( color: Theme.of(context).primaryColor.withValues(alpha:0.2)),
          ),
          isDense: true,
          hintText: 'where_to_go'.tr,
          hintStyle: textRegular.copyWith(
              color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha:0.5),
          ),
          suffixIcon: IconButton(tooltip: 'voice_search'.tr,
            color: Theme.of(context).hintColor,
            onPressed: () {
              Get.materialDialog(const VoiceSearchDialog(),barrierDismissible: false);
            },
            icon:AppImage(
              Images.microPhoneIcon,
              color: Get.isDarkMode? Theme.of(context).hintColor : null ,
              height: 20, width: 20,
            ),
          ),
          prefixIcon: IconButton(tooltip: 'search'.tr,
            color: Theme.of(context).hintColor,
            onPressed: () => Get.to(() => const SetDestinationScreen()),
            icon:AppImage(
              Images.homeSearchIcon,
              color: Get.isDarkMode? Theme.of(context).hintColor : null ,
              height: 20, width: 20,
            ),
          ),
        ),
        onTap: () => Get.to(() => const SetDestinationScreen()),
      ),
    );
  }
}
