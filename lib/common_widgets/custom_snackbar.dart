import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

/// eBoleia toast: flat, 12 radius, status colour with a status icon.
void customSnackBar(String? message, {bool isError = true, double margin = Dimensions.paddingSizeSmall}) {
  if(message != null && message.isNotEmpty) {
    ScaffoldMessenger.of(Get.context!).removeCurrentSnackBar();
    ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
    Get.showSnackbar(GetSnackBar(
      backgroundColor: isError ? AppColors.error : AppColors.success,
      messageText: Text(message, style: const TextStyle(
        fontFamily: AppTypography.fontFamily, fontWeight: AppTypography.medium, fontSize: 14, color: Colors.white, height: 1.35,
      )),
      icon: Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: Colors.white, size: 24),
      shouldIconPulse: false,
      duration: const Duration(seconds: 3),
      snackStyle: SnackStyle.FLOATING,
      margin: EdgeInsets.only(
          top: Dimensions.paddingSizeSmall,
          left: Dimensions.paddingSizeDefault,
          right: Dimensions.paddingSizeDefault,
          bottom: margin),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: AppRadius.button,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
    ));
  }
}
