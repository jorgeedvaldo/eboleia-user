import 'dart:io';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/get_material_route_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/location/view/access_location_screen.dart';

class BottomMenuController extends GetxController implements GetxService{

  int _currentTab = 0;
  int get currentTab => _currentTab;

  void resetNavBar() {
    _currentTab = 0;
  }

  /// Tab screens are rebuilt on every switch, so their initial loads are throttled per Dashboard
  /// instance. Pull-to-refresh bypasses this, and a new Dashboard (e.g. offAll after a trip) resets it.
  static const Duration tabReloadThrottle = Duration(seconds: 60);
  final Map<int, DateTime> _tabLoadedAt = {};

  bool shouldLoadTab(int tab) {
    DateTime? loadedAt = _tabLoadedAt[tab];
    return loadedAt == null || DateTime.now().difference(loadedAt) >= tabReloadThrottle;
  }

  void markTabLoaded(int tab) {
    _tabLoadedAt[tab] = DateTime.now();
  }

  void resetTabLoadTimes() {
    _tabLoadedAt.clear();
  }

  void setTabIndex(int index) {
    _currentTab = index;
     update();
  }

  void navigateToDashboard() {
    _currentTab = 0;
    if(Get.find<LocationController>().getUserAddress() != null) {
      Get.offAll(()=> const DashboardScreen());
    }else {
      Get.offAll(const AccessLocationScreen());
    }
  }

  void exitApp() {
    Get.materialBottomSheet(ConfirmationBottomsheetWidget(
      icon: Images.exitIcon,
      title: 'exit_app'.tr,
      description: 'do_you_want_to_exit_the_app'.tr,
      onYesPressed: (){
        SystemNavigator.pop();
        exit(0);
      },
      onNoPressed: ()=> Get.back(),
    ));
  }

}
