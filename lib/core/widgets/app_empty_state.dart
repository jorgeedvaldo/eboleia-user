import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/widgets/app_image.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';

/// Empty / error state: illustration or icon, title, optional message and action.
class AppEmptyState extends StatelessWidget {
  final String title;
  final String? message;
  final String? image;
  final IconData? icon;
  final Widget? action;
  final double imageSize;

  const AppEmptyState({super.key, required this.title, this.message, this.image, this.icon, this.action, this.imageSize = 120});

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (image != null)
            AppImage(image!, width: imageSize, height: imageSize, fit: BoxFit.contain)
          else if (icon != null)
            Container(
              width: 88, height: 88,
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: t.bodySmall?.color),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(message!, style: t.bodyMedium?.copyWith(color: t.bodySmall?.color), textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: AppSpacing.lg), action!],
        ]),
      ),
    );
  }
}
