import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

/// The pickup/destination marker info window, drawn in Flutter so it follows the app's
/// text style and theme (the native InfoWindow always uses the device font).
/// Place it in a Stack directly over the GoogleMap, aligned to the map's top-left.
class MapInfoWindowWidget extends StatelessWidget {
  const MapInfoWindowWidget({super.key});

  static const double _width = 220;
  /// Gap between the marker position and the bottom of the window, clearing the marker icon.
  static const double _markerGap = 30;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MapController>(id: MapController.infoWindowId, builder: (mapController) {
      final MapInfoWindowData? data = mapController.selectedInfoWindow;
      final Offset? offset = mapController.infoWindowOffset;
      if(data == null || offset == null) {
        return const SizedBox();
      }

      return Positioned(
        left: offset.dx - _width / 2,
        top: offset.dy - _markerGap,
        child: FractionalTranslation(
          translation: const Offset(0, -1),
          child: GestureDetector(
            onTap: mapController.hideInfoWindow,
            child: SizedBox(width: _width, child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: _width,
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  boxShadow: [BoxShadow(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.3),
                    blurRadius: 5, offset: const Offset(0, 2),
                  )],
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if(data.title.isNotEmpty)
                    Text(
                      data.title, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                      style: textMedium.copyWith(
                        fontSize: Dimensions.fontSizeSmall,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                  Text(
                    data.snippet, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ]),
              ),
              CustomPaint(size: const Size(14, 7), painter: _ArrowPainter(Theme.of(context).cardColor)),
            ])),
          ),
        ),
      );
    });
  }
}

class _ArrowPainter extends CustomPainter {
  final Color color;
  _ArrowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
}
