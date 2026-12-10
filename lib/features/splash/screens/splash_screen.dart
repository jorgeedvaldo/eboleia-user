import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/config_controller.dart';


class SplashScreen extends StatefulWidget {
  final Map<String,dynamic>? notificationData;
  const SplashScreen({super.key, this.notificationData});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;
  late AnimationController _controller;
  late Animation _animation;


  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1));
    _animation = Tween(begin: 0.0, end: 1.0).animate(_controller)
      ..addListener(() {
        setState(() {});
      });


    _controller.repeat(max: 1);
    _controller.forward();

    Get.find<ConfigController>().initSharedData();

    _checkConnectivity();

    // On web, onConnectivityChanged emits nothing until the connection changes, so the
    // listener above never starts routing and the app stayed on the splash. Check the
    // current state once as well; _route() ignores the duplicate call on mobile.
    Connectivity().checkConnectivity().then((List<ConnectivityResult> result) {
      if(mounted && result.any((ConnectivityResult r) => r != ConnectivityResult.none)) {
        _route();
      }
    });
  }

  /// True once routing has started (and stays true when it succeeded), so connectivity
  /// changes while the splash is showing don't run the startup flow again.
  bool _routed = false;
  bool _configFailed = false;

  void _checkConnectivity(){
    bool isFirst = true;
    _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> result) {
      // VPN, Ethernet, etc. count as connected too; only `none` means offline.
      bool isConnected = result.any((ConnectivityResult r) => r != ConnectivityResult.none);
      if(!isFirst || !isConnected) {
        ScaffoldMessenger.of(Get.context!).removeCurrentSnackBar();
        ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
        ScaffoldMessenger.of(Get.context!).showSnackBar(SnackBar(
          backgroundColor: isConnected ? Colors.green : Colors.red,
          duration: Duration(seconds: isConnected ? 3 : 6000),
          content: Text(
            isConnected ? 'connected'.tr : 'no_connection'.tr,
            textAlign: TextAlign.center,
          ),
        ));
        if(isConnected) {
          _route();

        }
      }else{
        ScaffoldMessenger.of(Get.context!).removeCurrentSnackBar();
        ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
        _route();
      }
      isFirst = false;
    });
  }

  Future<void> _route() async {
    if(_routed) return;
    _routed = true;
    if(_configFailed) {
      setState(() => _configFailed = false);
    }

    bool isConfigLoaded;
    try {
      isConfigLoaded = await LoginHelper().handleIncomingLinks(widget.notificationData);
    } catch (_) {
      isConfigLoaded = false;
    }
    if(!isConfigLoaded && mounted) {
      setState(() {
        _routed = false;
        _configFailed = true;
      });
    }
  }



  @override
  void dispose() {
    _controller.dispose();
    _onConnectivityChanged?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).cardColor),
        alignment: Alignment.bottomCenter,
        child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [

          Stack(alignment: AlignmentDirectional.bottomCenter, children: [

            Container(
              transform: Matrix4.translationValues(0, 320 - (320 * double.tryParse(_animation.value.toString())!), 0),
              child: Column(children: [
                Opacity(
                  opacity: _animation.value,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(start: 120 - ((120 * double.tryParse(_animation.value.toString())!))),
                    child: SvgPicture.asset(Images.splashSvgLogo),
                  ),
                ),
                SizedBox(height: Get.height * 0.25),
                
                SvgPicture.asset(Images.splashSvgBackground)
              ]),
            ),

          ]),

        ]),
      ),
      bottomNavigationBar: _configFailed ? SafeArea(child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: ButtonWidget(buttonText: 'retry'.tr, onPressed: _route),
      )) : null,
    );
  }
}
