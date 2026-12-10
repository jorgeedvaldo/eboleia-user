import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

const sfProLight = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w300,
);

const textRegular = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w400,
);

const textMedium = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w500,
);

const textSemiBold = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w600,
);

const textBold = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w700,
);

const textHeavy = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w900,
);

const textRobotoRegular = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w400,
);

const textRobotoMedium = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w500,
);

const textRobotoBold = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w700,
);

const textRobotoBlack = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w900,
);

// Getters, not variables: they are read each time a widget builds, so they follow the theme
// that is on screen now instead of the one active when this file was first loaded.
// Flat design: only very soft shadows (and none in dark mode).
List<BoxShadow>? get searchBoxShadow => Get.isDarkMode ? null : const [BoxShadow(
    offset: Offset(0,2),
    color: Color(0x0F000000), blurRadius: 8)];


List<BoxShadow>? get cardShadow => Get.isDarkMode? null:[BoxShadow(
  offset: const Offset(0, 2),
  blurRadius: 8,
  color: Colors.black.withValues(alpha:0.05),
)];


List<BoxShadow>? get shadow => Get.isDarkMode ? null : [BoxShadow(
    offset: const Offset(0,2),
    color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)];
