import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_icons.dart';

/// Draws a bundled asset: SVG files (the eBoleia icon set in assets/icons) with
/// [SvgPicture], anything else with [Image.asset]. Takes the same arguments the app
/// passes to [Image.asset], so it can stand in for it wherever an icon may be an SVG.
///
/// Black eBoleia icons drawn without a [color] turn white in dark mode so they stay visible.
class AppImage extends StatelessWidget {
  final String name;
  final double? width;
  final double? height;
  final Color? color;
  final BoxFit? fit;
  final double? scale;
  final bool matchTextDirection;
  final String? package;

  const AppImage(this.name, {super.key, this.width, this.height, this.color, this.fit, this.scale,
    this.matchTextDirection = false, this.package});

  @override
  Widget build(BuildContext context) {
    if (!name.toLowerCase().endsWith('.svg')) {
      return Image.asset(name, width: width, height: height, color: color, fit: fit, scale: scale,
        matchTextDirection: matchTextDirection, package: package);
    }

    Color? tint = color;
    if (tint == null && name.startsWith(AppIcons.blackRoot) && Theme.of(context).brightness == Brightness.dark) {
      tint = Colors.white;
    }
    return SvgPicture.asset(
      name,
      width: width,
      height: height,
      fit: fit ?? BoxFit.contain,
      matchTextDirection: matchTextDirection,
      package: package,
      colorFilter: tint == null ? null : ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
