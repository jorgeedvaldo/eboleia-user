import 'dart:async';
import 'dart:ui' show PathMetric;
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
  /// Plays the intro once (corners, logo, route, pins).
  late AnimationController _controller;
  /// Loops after the intro while the app loads: a pulse on the destination pin.
  late AnimationController _pulse;


  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _controller.forward().whenComplete(() {
      if(mounted) _pulse.repeat();
    });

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
    _pulse.dispose();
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
          animation: Listenable.merge([_controller, _pulse]),
          builder: (context, _) {
            final double v = _controller.value;
            return LayoutBuilder(builder: (context, constraints) {
              final Size size = constraints.biggest;
              final double logoWidth = (size.width * 0.78).clamp(0.0, 420.0);
              final double logoT = _interval(v, 0.18, 0.62, Curves.easeOutBack);
              final double logoFade = _interval(v, 0.18, 0.45, Curves.easeOut);
              final double shine = _interval(v, 0.62, 0.92, Curves.easeInOut);

              return Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _SplashCornersPainter(
                  progress: _interval(v, 0.0, 0.42, Curves.easeOutCubic),
                  swoosh: _interval(v, 0.22, 0.6, Curves.easeOutCubic),
                ))),

                Positioned.fill(child: CustomPaint(painter: _SplashRoutePainter(
                  origin: _interval(v, 0.5, 0.66, Curves.easeOutBack),
                  route: _interval(v, 0.6, 0.88, Curves.easeInOut),
                  destination: _interval(v, 0.8, 1.0, Curves.bounceOut),
                  pulse: _pulse.isAnimating ? _pulse.value : 0,
                ))),

                Positioned(
                  left: 0, right: 0, top: size.height * 0.467 - logoWidth * 0.265,
                  child: Center(child: Opacity(
                    opacity: logoFade,
                    child: Transform.translate(
                      offset: Offset(0, 24 * (1 - logoT)),
                      child: Transform.scale(
                        scale: 0.72 + 0.28 * logoT,
                        child: Semantics(
                          label: AppConstants.appName,
                          image: true,
                          child: ShaderMask(
                            blendMode: BlendMode.srcATop,
                            shaderCallback: (Rect bounds) => _shineShader(bounds, shine),
                            child: AppImage(Images.splashLogo, width: logoWidth, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  )),
                ),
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
      colors: [Colors.transparent, Colors.white.withValues(alpha: 0.55), Colors.transparent],
      stops: [(c - 0.12).clamp(0.0, 1.0), c.clamp(0.0, 1.0), (c + 0.12).clamp(0.0, 1.0)],
    ).createShader(bounds);
  }
}

/// Black corner shapes (top-left, bottom-right) with a white swoosh, as in the brand splash.
/// [progress] slides the corners in; [swoosh] grows the white swoosh along the edge.
class _SplashCornersPainter extends CustomPainter {
  final double progress;
  final double swoosh;
  const _SplashCornersPainter({required this.progress, required this.swoosh});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final Paint black = Paint()..color = AppColors.secondary;
    final Paint white = Paint()..color = Colors.white;

    // Top-left corner, sliding in from the top-left.
    canvas.save();
    canvas.translate(-w * 0.5 * (1 - progress), -h * 0.14 * (1 - progress));
    canvas.drawPath(Path()
      ..moveTo(0, 0)..lineTo(w * 0.46, 0)
      ..cubicTo(w * 0.30, h * 0.035, w * 0.12, h * 0.06, 0, h * 0.115)..close(), black);
    if(swoosh > 0) {
      canvas.drawPath(_swoosh(
        Offset(w * 0.18, h * 0.072), Offset(w * 0.30, h * 0.050), Offset(w * 0.40, h * 0.022), Offset(w * 0.47, 0),
        thickness: h * 0.016, t: swoosh,
      ), white);
    }
    canvas.restore();

    // Bottom-right corner, sliding in from the bottom-right.
    canvas.save();
    canvas.translate(w * 0.5 * (1 - progress), h * 0.14 * (1 - progress));
    canvas.drawPath(Path()
      ..moveTo(w, h)..lineTo(w * 0.66, h)
      ..cubicTo(w * 0.78, h * 0.965, w * 0.90, h * 0.94, w, h * 0.912)..close(), black);
    if(swoosh > 0) {
      canvas.drawPath(_swoosh(
        Offset(w * 0.56, h), Offset(w * 0.66, h * 0.965), Offset(w * 0.76, h * 0.94), Offset(w * 0.87, h * 0.925),
        thickness: h * 0.014, t: swoosh,
      ), white);
    }
    canvas.restore();
  }

  /// A tapered crescent along the cubic p0..p3, drawn up to fraction [t] of its length.
  Path _swoosh(Offset p0, Offset p1, Offset p2, Offset p3, {required double thickness, required double t}) {
    const int steps = 32;
    final int n = (steps * t).ceil().clamp(1, steps);
    final List<Offset> top = [], bottom = [];
    for(int i = 0; i <= n; i++) {
      final double u = (i / steps).clamp(0.0, t);
      final Offset p = _cubic(p0, p1, p2, p3, u);
      final Offset d = _cubicDerivative(p0, p1, p2, p3, u);
      final double len = d.distance == 0 ? 1 : d.distance;
      final Offset normal = Offset(-d.dy / len, d.dx / len);
      // Thin at both ends, thickest in the middle.
      final double half = thickness * 0.5 * (4 * u * (1 - u));
      top.add(p + normal * half);
      bottom.add(p - normal * half);
    }
    final Path path = Path()..moveTo(top.first.dx, top.first.dy);
    for(final Offset o in top.skip(1)) { path.lineTo(o.dx, o.dy); }
    for(final Offset o in bottom.reversed) { path.lineTo(o.dx, o.dy); }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _SplashCornersPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.swoosh != swoosh;
}

/// Origin pin, dashed route and destination pin under the logo.
class _SplashRoutePainter extends CustomPainter {
  final double origin;
  final double route;
  final double destination;
  final double pulse;
  const _SplashRoutePainter({required this.origin, required this.route, required this.destination, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final double unit = w.clamp(0.0, 480.0) / 941 * 1.0;
    final Offset from = Offset(w * 0.185, h * 0.742);
    final Offset to = Offset(w * 0.805, h * 0.680);

    // Dashed route, drawn progressively from the origin to the destination.
    if(route > 0) {
      final Path path = Path()
        ..moveTo(from.dx + 20 * unit, from.dy - 4 * unit)
        ..cubicTo(w * 0.38, h * 0.700, w * 0.58, h * 0.760, to.dx - 24 * unit, to.dy);
      final Paint dash = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = (4 * unit).clamp(1.5, 3.0)
        ..strokeCap = StrokeCap.round;
      for(final PathMetric metric in path.computeMetrics()) {
        final double total = metric.length * route;
        final double dashLength = 22 * unit, gap = 14 * unit;
        double d = 0;
        while(d < total) {
          canvas.drawPath(metric.extractPath(d, (d + dashLength).clamp(0, total)), dash);
          d += dashLength + gap;
        }
      }
    }

    if(origin > 0) {
      _drawPin(canvas, from, size: 64 * unit, t: origin, drop: 30 * unit);
    }
    if(destination > 0) {
      if(pulse > 0) {
        // Expanding ring under the destination pin while the app loads.
        final Paint ring = Paint()
          ..color = Colors.white.withValues(alpha: 0.6 * (1 - pulse))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawOval(Rect.fromCenter(center: to, width: 60 * unit + 110 * unit * pulse, height: 16 * unit + 32 * unit * pulse), ring);
      }
      _drawPin(canvas, to, size: 96 * unit, t: destination, drop: 70 * unit);
    }
  }

  /// White map pin with a yellow hole, its tip at [tip], dropping in as [t] goes 0..1.
  void _drawPin(Canvas canvas, Offset tip, {required double size, required double t, required double drop}) {
    final Paint white = Paint()..color = Colors.white;
    final double opacity = t.clamp(0.0, 1.0);

    // Shadow (a flat white ellipse) grows as the pin lands.
    canvas.drawOval(Rect.fromCenter(center: tip, width: size * 0.62 * opacity, height: size * 0.17 * opacity),
      Paint()..color = Colors.white.withValues(alpha: 0.85 * opacity));

    final Offset pinTip = tip.translate(0, -size * 0.08 - drop * (1 - t));
    final double r = size * 0.42;
    final Offset c = pinTip.translate(0, -size * 1.0 + r);
    final Path pin = Path()
      ..moveTo(pinTip.dx, pinTip.dy)
      ..cubicTo(pinTip.dx - r * 0.35, pinTip.dy - r * 0.6, c.dx - r, c.dy + r * 0.55, c.dx - r, c.dy)
      ..arcToPoint(Offset(c.dx + r, c.dy), radius: Radius.circular(r))
      ..cubicTo(c.dx + r, c.dy + r * 0.55, pinTip.dx + r * 0.35, pinTip.dy - r * 0.6, pinTip.dx, pinTip.dy)
      ..close();
    canvas.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: opacity));
    canvas.drawPath(pin, white);
    canvas.drawCircle(c, r * 0.46, Paint()..color = AppColors.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashRoutePainter oldDelegate) =>
      oldDelegate.origin != origin || oldDelegate.route != route ||
      oldDelegate.destination != destination || oldDelegate.pulse != pulse;
}

Offset _cubic(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
  final double u = 1 - t;
  return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t);
}

Offset _cubicDerivative(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
  final double u = 1 - t;
  return (p1 - p0) * (3 * u * u) + (p2 - p1) * (6 * u * t) + (p3 - p2) * (3 * t * t);
}
