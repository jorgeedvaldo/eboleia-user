import 'dart:async';
import 'dart:ui' show PathMetric, Tangent;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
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

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;
  /// Plays the intro once (corners, light sweep on the logo, pins, route).
  late AnimationController _controller;
  /// Runs after the intro while the app loads: moving dashes, the vehicle
  /// travelling along the route and the halo on the destination pin.
  /// Its 40 s period is a multiple of every loop below (1 s, 1.6 s, 2.5 s).
  late AnimationController _loop;


  @override
  void initState() {
    super.initState();

    // The intro never holds the app back: routing starts in parallel below.
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _loop = AnimationController(vsync: this, duration: const Duration(seconds: _SplashRoutePainter.loopSeconds));
    // Keep the native / web launch screen (which already shows the logo) until the logo image
    // is ready, so the first Flutter frame never shows the yellow background without it.
    WidgetsBinding.instance.deferFirstFrame();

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

  bool _precacheStarted = false;
  bool _firstFrameAllowed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if(!_precacheStarted) {
      _precacheStarted = true;
      precacheImage(AssetImage(Images.splashLogo), context)
          .timeout(const Duration(seconds: 2))
          .catchError((_) {})
          .whenComplete(_showFirstFrame);
    }
  }

  /// Lets Flutter draw its first frame and starts the intro animation.
  void _showFirstFrame() {
    if(_firstFrameAllowed) return;
    _firstFrameAllowed = true;
    WidgetsBinding.instance.allowFirstFrame();
    if(!mounted) return;
    _controller.forward().whenComplete(() {
      if(mounted && !MediaQuery.of(context).disableAnimations) _loop.repeat();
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
    // Never leave the first frame held back (e.g. if the splash closes before the logo loads).
    if(!_firstFrameAllowed) {
      _firstFrameAllowed = true;
      WidgetsBinding.instance.allowFirstFrame();
    }
    _controller.dispose();
    _loop.dispose();
    _onConnectivityChanged?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    // Respect the system "reduce motion" setting: show the final frame straight away.
    if(MediaQuery.of(context).disableAnimations && _controller.isAnimating) {
      _controller.value = 1;
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        // The splash keeps the brand look (yellow, black corners) in both themes.
        backgroundColor: AppColors.primary,
        body: AnimatedBuilder(
          animation: Listenable.merge([_controller, _loop]),
          builder: (context, _) {
            final double v = _controller.value;
            return LayoutBuilder(builder: (context, constraints) {
              final _SplashLayout layout = _SplashLayout(constraints.biggest);
              final Rect logo = layout.rect(const Rect.fromLTWH(96, 575, 734, 390));

              return Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _SplashCornersPainter(
                  layout: layout,
                  progress: _interval(v, 0.0, 0.4, Curves.easeOutCubic),
                ))),

                // The logo is on screen from the first frame, at the same place and size as on the
                // native / web launch screen, so the app never shows an empty yellow screen.
                Positioned.fromRect(rect: logo, child: Semantics(
                  label: AppConstants.appName,
                  image: true,
                  child: ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (Rect bounds) => _shineShader(bounds, _interval(v, 0.3, 0.75, Curves.easeInOut)),
                    child: AppImage(Images.splashLogo, width: logo.width, height: logo.height, fit: BoxFit.contain),
                  ),
                )),

                Positioned.fill(child: CustomPaint(painter: _SplashRoutePainter(
                  layout: layout,
                  origin: _interval(v, 0.4, 0.6, Curves.easeOutBack),
                  route: _interval(v, 0.5, 0.85, Curves.easeInOut),
                  destination: _interval(v, 0.75, 1.0, Curves.elasticOut),
                  seconds: _loop.isAnimating || _loop.value > 0 ? _loop.value * _SplashRoutePainter.loopSeconds : null,
                ))),
              ]);
            });
          },
        ),
        bottomNavigationBar: _configFailed ? SafeArea(child: Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: ButtonWidget(
            buttonText: 'retry'.tr, onPressed: _route,
            backgroundColor: AppColors.secondary, textColor: Colors.white,
          ),
        )) : null,
      ),
    );
  }

  /// Maps the intro progress [v] to 0..1 within [begin]..[end], eased by [curve].
  static double _interval(double v, double begin, double end, Curve curve) {
    final double t = ((v - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  /// A soft diagonal highlight that sweeps once across the logo.
  static Shader _shineShader(Rect bounds, double t) {
    if(t <= 0 || t >= 1) {
      return const LinearGradient(colors: [Colors.transparent, Colors.transparent]).createShader(bounds);
    }
    final double c = -0.3 + 1.6 * t;
    return LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Colors.transparent, Colors.white.withValues(alpha: 0.5), Colors.transparent],
      stops: [(c - 0.12).clamp(0.0, 1.0), c.clamp(0.0, 1.0), (c + 0.12).clamp(0.0, 1.0)],
    ).createShader(bounds);
  }
}

/// Maps the splash kit's 928 × 1648 reference artboard onto the screen.
///
/// The centre composition (logo, route and pins) is scaled uniformly with the logo exactly in
/// the middle of the screen (where the native and web launch screens show it); the corner
/// artwork is anchored to the corners.
class _SplashLayout {
  static const double artW = 928, artH = 1648;
  final Size size;
  late final double scale = (size.width / artW) < (size.height / artH) ? size.width / artW : size.height / artH;
  /// Centre of the logo on the artboard (logo at 96,575, 734 × 390).
  static const Offset logoCentre = Offset(96 + 734 / 2, 575 + 390 / 2);
  late final Offset origin = Offset(size.width / 2 - logoCentre.dx * scale, size.height / 2 - logoCentre.dy * scale);

  _SplashLayout(this.size);

  /// A point of the centre composition, in screen coordinates.
  Offset point(double x, double y) => origin + Offset(x * scale, y * scale);

  Rect rect(Rect r) => Rect.fromLTWH(origin.dx + r.left * scale, origin.dy + r.top * scale, r.width * scale, r.height * scale);
}

/// Black corner shapes with white swooshes (corner_curves.svg from the splash kit).
/// [progress] slides each corner in from its side of the screen.
class _SplashCornersPainter extends CustomPainter {
  final _SplashLayout layout;
  final double progress;
  const _SplashCornersPainter({required this.layout, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    // Corners scale with the screen width, so they cover the same share of every phone.
    final double s = size.width / _SplashLayout.artW;
    final Paint black = Paint()..color = AppColors.secondary;
    final Paint white = Paint()..color = Colors.white;
    final double away = 1 - progress;

    canvas.save();
    canvas.translate(-200 * s * away, -200 * s * away);
    canvas.scale(s);
    canvas.drawPath(Path()..moveTo(0, 0)..lineTo(258, 0)..cubicTo(191, 80, 91, 111, 0, 183)..close(), black);
    canvas.drawPath(Path()..moveTo(175, 114)..quadraticBezierTo(282, 58, 322, 0)..lineTo(370, 0)
      ..quadraticBezierTo(287, 76, 175, 114)..close(), white);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width + 200 * s * away, size.height + 200 * s * away);
    canvas.scale(s);
    canvas.translate(-_SplashLayout.artW, -_SplashLayout.artH);
    canvas.drawPath(Path()..moveTo(928, 1504)..quadraticBezierTo(784, 1554, 673, 1648)..lineTo(928, 1648)..close(), black);
    canvas.drawPath(Path()..moveTo(520, 1648)..quadraticBezierTo(658, 1553, 800, 1519)
      ..quadraticBezierTo(674, 1570, 594, 1648)..close(), white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashCornersPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.layout.size != layout.size;
}

/// The animated trip under the logo (route_complete.svg and eBoleia_rota_animada.html):
/// origin pin, dashed route that keeps flowing towards the destination, a vehicle dot
/// travelling along it, and a pulsing halo on the destination pin.
class _SplashRoutePainter extends CustomPainter {
  static const int loopSeconds = 40;

  final _SplashLayout layout;
  /// Intro progress of the origin pin, the route drawing and the destination pin (0..1).
  final double origin, route, destination;
  /// Seconds since the loop started, or null before it starts.
  final double? seconds;

  const _SplashRoutePainter({required this.layout, required this.origin, required this.route,
    required this.destination, required this.seconds});

  /// M191 1227 C320 1150 342 1174 420 1188 S548 1207 600 1168 S676 1120 720 1121
  static Path _routePath() => Path()
    ..moveTo(191, 1227)
    ..cubicTo(320, 1150, 342, 1174, 420, 1188)
    ..cubicTo(498, 1202, 548, 1207, 600, 1168)
    ..cubicTo(652, 1129, 676, 1120, 720, 1121);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(layout.origin.dx, layout.origin.dy);
    canvas.scale(layout.scale);

    final double? t = seconds;
    final PathMetric metric = _routePath().computeMetrics().first;

    // Dashed route (dasharray 16 12), drawn in during the intro, then flowing forward.
    if(route > 0) {
      final Paint dash = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.4 / layout.scale).clamp(2.4, 6.0) // at least ~2.4 px on screen
        ..strokeCap = StrokeCap.round;
      const double on = 16, off = 12, period = on + off;
      final double visible = metric.length * route;
      // 2 dash periods per second, as in the HTML reference.
      double d = t == null ? 0 : -((t * period * 2) % period);
      while(d < visible) {
        final double a = d.clamp(0.0, visible), b = (d + on).clamp(0.0, visible);
        if(b > a) canvas.drawPath(metric.extractPath(a, b), dash);
        d += period;
      }
    }

    if(origin > 0) {
      _drawPin(canvas, const Offset(171, 1199), scale: 0.59, t: origin);
    }

    if(destination > 0) {
      if(t != null) {
        // Halo: radius 12→25→12 and opacity .5→0→.5 over 1.6 s (pin head radius 12 in the HTML).
        final double phase = (t % 1.6) / 1.6;
        final double k = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
        canvas.drawCircle(const Offset(746, 1059), 31 * (1 + 13 / 12 * k),
          Paint()..color = Colors.white.withValues(alpha: 0.5 * (1 - k)));
      }
      _drawPin(canvas, const Offset(746, 1064), scale: 1, t: destination);
    }

    // Vehicle: a black dot travelling from origin to destination every 2.5 s.
    if(t != null) {
      final Tangent? pos = metric.getTangentForOffset(metric.length * ((t % 2.5) / 2.5));
      if(pos != null) {
        canvas.drawCircle(pos.position, 10, Paint()..color = AppColors.secondary);
      }
    }
    canvas.restore();
  }

  /// White pin with a hole and a ground shadow (location_pin.svg), popping in from its tip.
  void _drawPin(Canvas canvas, Offset at, {required double scale, required double t}) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(scale);
    final Paint white = Paint()..color = Colors.white;

    // Shadow grows with the pin.
    final double grow = t.clamp(0.0, 1.0);
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 58), width: 34 * grow, height: 12 * grow), white);

    // Pin scales up from its tip (0, 46).
    canvas.translate(0, 46);
    canvas.scale(t);
    canvas.translate(0, -46);
    final Path pin = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(0, -36)
      ..arcToPoint(const Offset(31, -5), radius: const Radius.circular(31))
      ..cubicTo(31, 12, 0, 46, 0, 46)
      ..cubicTo(0, 46, -31, 12, -31, -5)
      ..arcToPoint(const Offset(0, -36), radius: const Radius.circular(31))
      ..close()
      ..addOval(Rect.fromCircle(center: const Offset(0, -6), radius: 15));
    canvas.drawPath(pin, white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashRoutePainter oldDelegate) =>
      oldDelegate.origin != origin || oldDelegate.route != route || oldDelegate.destination != destination ||
      oldDelegate.seconds != seconds || oldDelegate.layout.size != layout.size;
}
