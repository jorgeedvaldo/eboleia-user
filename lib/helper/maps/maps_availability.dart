import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/core/theme/app_icons.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';

import 'maps_loader_stub.dart' if (dart.library.js_interop) 'maps_loader_web.dart' as loader;

/// Whether Google Maps can be drawn. Always true on mobile; on web it needs the
/// Maps JavaScript API, loaded with the backend's `map_api_key` or AppConstants.googleMapsApiKey.
class MapsAvailability {
  MapsAvailability._();

  static final ValueNotifier<bool> ready = ValueNotifier<bool>(loader.isGoogleMapsLoaded());

  /// Loads the Maps JavaScript API on web when [apiKey] is set. No-op elsewhere.
  static Future<void> ensureLoaded(String? apiKey) async {
    if (ready.value || apiKey == null || apiKey.trim().isEmpty) return;
    ready.value = await loader.loadGoogleMapsScript(apiKey.trim());
  }
}

/// Shows [child] (a GoogleMap) only when maps are available; otherwise a neutral
/// panel, so the screen around it keeps working instead of failing to build.
class MapsGuard extends StatelessWidget {
  final Widget child;
  const MapsGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: MapsAvailability.ready,
      builder: (context, available, _) {
        if (available) return child;
        final ThemeData theme = Theme.of(context);
        return Container(
          color: theme.colorScheme.surface,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl + AppSpacing.xs, vertical: AppSpacing.md),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AppImage(AppIcons.locationMap, width: 48, height: 48, color: theme.hintColor),
            const SizedBox(height: AppSpacing.sm),
            Text('map_unavailable'.tr, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)),
          ]),
        );
      },
    );
  }
}
