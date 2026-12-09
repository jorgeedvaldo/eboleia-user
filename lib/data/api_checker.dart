import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/auth/domain/models/error_response.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';

class ApiChecker {
  static void checkApi(Response response) {
    if(response.statusCode == 401) {
      Get.find<ConfigController>().removeSharedData();
      LoginHelper.checkLoginMedium();
      return;
    }

    // Transport failures (body == null) and HTML/plain-text error pages are not JSON maps.
    if(response.body is! Map) {
      showCustomSnackBar(response.statusText ?? ApiClient.noInternetMessage);
      return;
    }

    if(response.statusCode == 500) {
      showCustomSnackBar(response.statusText ?? ApiClient.noInternetMessage);

    }else {
      String? firstError;
      try {
        final ErrorResponse errorResponse = ErrorResponse.fromJson(Map<String, dynamic>.from(response.body as Map));
        firstError = (errorResponse.errors?.isNotEmpty ?? false) ? errorResponse.errors!.first.message : null;
      } catch (_) {
        firstError = null;
      }
      showCustomSnackBar(firstError ?? response.body['message']?.toString() ?? response.statusText ?? ApiClient.noInternetMessage);

    }
  }
}
