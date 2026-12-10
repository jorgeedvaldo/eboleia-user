import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/widgets/app_loading.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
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


  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..addListener(() => setState(() {}));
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
          backgroundColor: isConnected ? AppColors.success : AppColors.error,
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
    final double t = Curves.easeOutCubic.transform(_controller.value.clamp(0.0, 1.0));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        // The splash keeps the brand look (white with yellow curves) in both themes.
        backgroundColor: Colors.white,
        body: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: _SplashCurvesPainter())),

          SafeArea(child: LayoutBuilder(builder: (context, constraints) {
            final double width = constraints.maxWidth.clamp(0, 480).toDouble();
            return Center(child: SizedBox(width: width, child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Opacity(opacity: t, child: Transform.scale(
                  scale: 0.92 + 0.08 * t,
                  child: Semantics(
                    label: AppConstants.appName,
                    image: true,
                    child: AppImage(Images.eboleiaLogoTagline, width: width * 0.86, fit: BoxFit.contain),
                  ),
                )),
                SizedBox(height: constraints.maxHeight * 0.05),

                Opacity(opacity: t, child: Transform.translate(
                  offset: Offset(0, 16 * (1 - t)),
                  child: ExcludeSemantics(child: AppImage(Images.splashServices, width: width * 0.76, fit: BoxFit.contain)),
                )),
                SizedBox(height: constraints.maxHeight * 0.08),

                if(!_configFailed)
                  const AppLoader(size: 40, strokeWidth: 4, color: AppColors.primary),
              ]),
            )));
          })),
        ]),
        bottomNavigationBar: _configFailed ? SafeArea(child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: ButtonWidget(buttonText: 'retry'.tr, onPressed: _route),
        )) : null,
      ),
    );
  }
}

/// Flat yellow curves in the top-left and bottom-right corners (as in the brand splash).
class _SplashCurvesPainter extends CustomPainter {
  const _SplashCurvesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final Paint main = Paint()..color = AppColors.primary;
    final Paint soft = Paint()..color = AppColors.primary.withValues(alpha: 0.35);

    // Top-left
    canvas.drawPath(Path()
      ..moveTo(0, 0)..lineTo(w * 0.62, 0)
      ..cubicTo(w * 0.42, h * 0.05, w * 0.18, h * 0.07, 0, h * 0.17)..close(), soft);
    canvas.drawPath(Path()
      ..moveTo(0, 0)..lineTo(w * 0.52, 0)
      ..cubicTo(w * 0.36, h * 0.04, w * 0.14, h * 0.06, 0, h * 0.14)..close(), main);

    // Bottom-right
    canvas.drawPath(Path()
      ..moveTo(w, h)..lineTo(0, h)
      ..cubicTo(w * 0.30, h * 0.90, w * 0.70, h * 0.88, w, h * 0.76)..close(), soft);
    canvas.drawPath(Path()
      ..moveTo(w, h)..lineTo(w * 0.08, h)
      ..cubicTo(w * 0.38, h * 0.92, w * 0.72, h * 0.90, w, h * 0.80)..close(), main);
  }

  @override
  bool shouldRepaint(covariant _SplashCurvesPainter oldDelegate) => false;
}
